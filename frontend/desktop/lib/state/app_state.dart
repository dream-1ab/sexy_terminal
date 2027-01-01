import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:xterm/xterm.dart';

import 'package:grpc/grpc.dart' show CallOptions, GrpcError, StatusCode;

import '../daemon/connection.dart';
import '../daemon/ssh_setup.dart';
import '../daemon/generated/terminal.pbgrpc.dart';
import '../entities/terminal_appearance.dart';
import '../entities/terminal_theme_preset.dart';
import 'theme_preset_store.dart';

enum ConnectionStatus { connected, disconnected, disabled, connecting }

class ConnectionGroup {
  ConnectionGroup(this.profile, {this.enabled = true});
  bool enabled;
  ConnectionProfile profile;
  bool daemonStopped = false;
  DaemonConnection? connection;
  SessionList? listing;
  DaemonStatus? lastDaemonStatus;
  String? error;
  bool loading = false;
  StreamSubscription<ChangeNotice>? updates;
  Timer? statusRetry;
  DaemonIssue? daemonIssue;
  int listingVersion = 0;

  bool get connected =>
      enabled &&
      !daemonStopped &&
      connection != null &&
      error == null &&
      !loading;

  ConnectionStatus get status => !enabled
      ? ConnectionStatus.disabled
      : loading
      ? ConnectionStatus.connecting
      : connected
      ? ConnectionStatus.connected
      : ConnectionStatus.disconnected;

  String get statusLabel => !enabled
      ? 'Disabled'
      : loading
      ? 'Connecting…'
      : daemonStopped
      ? 'Daemon stopped'
      : connected
      ? 'Connected'
      : 'Disconnected';

  String? get daemonVersionLabel {
    final version = lastDaemonStatus?.version;
    if (version == null || version.isEmpty) return null;
    return '${connected ? 'Daemon' : 'Last reported daemon'} $version';
  }

  Iterable<DaemonWorkspace> get workspaces {
    final connection = this.connection;
    final listing = this.listing;
    if (connection == null || listing == null) return [];
    return listing.workspaces.map(
      (name) => DaemonWorkspace(
        connection,
        name,
        listing.sessions
            .where((session) => session.session.workspace == name)
            .toList(),
      ),
    );
  }
}

class AppState extends ChangeNotifier {
  AppState({
    this.includeLocal = true,
    this.connectionFactory,
    this.themeAsset = 'assets/gogh_themes.json',
  });

  final bool includeLocal;
  final DaemonConnection Function(ConnectionProfile)? connectionFactory;
  final String themeAsset;

  DaemonConnection _connection(ConnectionProfile profile) =>
      connectionFactory?.call(profile) ?? DaemonConnection(profile);

  final _themeStore = ThemePresetStore.instance;
  final connections = <ConnectionGroup>[];
  final activatedWorkspaceIds = <String>[];
  late File _saved;
  File? _layoutFile;
  final _layouts = <String, Map<String, dynamic>>{};
  Future<void> _layoutWrite = Future.value();
  Future<void> _connectionWrite = Future.value();
  bool _closing = false;

  List<TerminalThemePreset> get themePresets => _themeStore.presets;
  TerminalTheme get globalTheme => _themeStore.globalTheme;
  TerminalAppearanceProfile get globalAppearance =>
      _themeStore.globalAppearance;
  String get globalThemeId => _themeStore.globalThemeId;

  Future<void> initialize() async {
    await _themeStore.initialize(asset: themeAsset);
    final directory = await getApplicationSupportDirectory();
    _saved = File('${directory.path}/daemon_connections.json');
    final layoutFile = _layoutFile = File(
      '${directory.path}/daemon_dock_layouts.json',
    );
    if (await layoutFile.exists()) {
      try {
        final layouts =
            jsonDecode(await layoutFile.readAsString()) as Map<String, dynamic>;
        for (final entry in layouts.entries) {
          if (entry.value is Map<String, dynamic>)
            _layouts[entry.key] = entry.value;
        }
      } on FormatException catch (error) {
        debugPrint('Could not read dock layouts: $error');
      }
    }
    if (await _saved.exists()) {
      final entries = jsonDecode(await _saved.readAsString()) as List;
      connections.addAll(
        entries.map(
          (entry) => ConnectionGroup(
            ConnectionProfile.fromJson((entry as Map).cast<String, dynamic>()),
            enabled: entry['enabled'] != false,
          )..daemonStopped = entry['daemonStopped'] == true,
        ),
      );
    }
    if (includeLocal && !connections.any((group) => !group.profile.remote)) {
      var label = 'Localhost';
      for (
        var suffix = 2;
        connections.any((group) => group.profile.label == label);
        suffix++
      ) {
        label = 'Localhost ($suffix)';
      }
      connections.insert(
        0,
        ConnectionGroup(ConnectionProfile(label, 'sexy_terminald')),
      );
    }
    for (final group in connections) {
      unawaited(refresh(group));
    }
  }

  Future<void> addConnection(
    ConnectionProfile profile, {
    ConnectionGroup? replacing,
    void Function(String)? onProgress,
    Future<bool> Function(String?)? confirmUpload,
  }) async {
    if (replacing != null) _ensureEditable(replacing);
    if (connections.any(
      (group) => group != replacing && group.profile.label == profile.label,
    )) {
      throw ArgumentError('A connection already uses this label');
    }
    if (replacing != null && (!replacing.enabled || replacing.daemonStopped)) {
      final updated = [...connections];
      updated[updated.indexOf(replacing)] = ConnectionGroup(
        profile,
        enabled: replacing.enabled,
      )..daemonStopped = replacing.daemonStopped;
      await _saveConnections(updated);
      connections
        ..clear()
        ..addAll(updated);
      notifyListeners();
      return;
    }
    final connection = _connection(profile);
    try {
      final listing = await connection.connect(
        startForwards: false,
        onProgress: onProgress,
        confirmUpload: confirmUpload,
      );
      if (_closing) {
        await connection.close();
        return;
      }
      if (replacing != null) _ensureEditable(replacing);
      final group = ConnectionGroup(profile)
        ..connection = connection
        ..lastDaemonStatus = connection.reportedStatus
        ..listing = listing;
      final updated = [...connections];
      if (replacing == null) {
        updated.add(group);
      } else {
        updated[updated.indexOf(replacing)] = group;
      }
      await _saveConnections(updated);
      connections
        ..clear()
        ..addAll(updated);
      if (replacing != null) await _disconnect(replacing);
      group.updates = _watch(group, connection);
      unawaited(connection.startPortForwarding());
      notifyListeners();
    } catch (error) {
      await connection.close();
      throw StateError([error.toString(), ?connection.relayError].join('\n'));
    }
  }

  Future<void> setConnectionEnabled(ConnectionGroup group, bool enabled) async {
    _ensureEditable(group);
    if (group.enabled == enabled) return;
    group.loading = true;
    group.enabled = enabled;
    notifyListeners();
    try {
      try {
        await _saveConnections(connections);
      } catch (_) {
        group.enabled = !enabled;
        rethrow;
      }
      if (!enabled) {
        await _disconnect(group);
        group.connection = null;
        group.updates = null;
        group.listing = null;
        group.error = null;
        group.daemonIssue = null;
      }
    } finally {
      group.loading = false;
      notifyListeners();
    }
    if (enabled) await refresh(group);
  }

  Future<void> removeConnection(ConnectionGroup group) async {
    _ensureEditable(group);
    final updated = connections.where((item) => item != group).toList();
    await _saveConnections(updated);
    connections.remove(group);
    await _disconnect(group);
    notifyListeners();
  }

  void _ensureEditable(ConnectionGroup group) {
    if (!connections.contains(group) || group.loading) {
      throw StateError('Wait for the connection to finish updating.');
    }
    if (activatedWorkspaceIds.any(
      (id) => (jsonDecode(id) as List).first == group.profile.label,
    )) {
      throw StateError('Close this connection’s workspace windows first.');
    }
  }

  Future<void> _saveConnections(List<ConnectionGroup> groups) {
    final write = _connectionWrite.then((_) async {
      await _saved.parent.create(recursive: true);
      final temporary = await File('${_saved.path}.tmp').writeAsString(
        jsonEncode([
          for (final group in groups)
            {
              ...group.profile.toJson(),
              'enabled': group.enabled,
              if (group.daemonStopped) 'daemonStopped': true,
            },
        ]),
      );
      await temporary.rename(_saved.path);
    });
    _connectionWrite = write.catchError((Object _) {});
    return write;
  }

  Future<void> _disconnect(ConnectionGroup group) async {
    group.statusRetry?.cancel();
    group.statusRetry = null;
    await group.updates?.cancel();
    await group.connection?.close();
  }

  Future<void> testSshConnection(ConnectionProfile profile) async {
    final transporter = _connection(profile).sshTransporter;
    if (transporter == null) throw StateError('SSH transport unavailable.');
    try {
      await transporter.connect();
    } finally {
      await transporter.close();
    }
  }

  Future<void> saveDaemonCommand(ConnectionGroup group, String command) async {
    _ensureEditable(group);
    final previous = group.profile;
    group.loading = true;
    notifyListeners();
    try {
      group.profile = ConnectionProfile.fromJson({
        ...previous.toJson(),
        'executable': command,
      });
      await _saveConnections(connections);
    } catch (_) {
      group.profile = previous;
      rethrow;
    } finally {
      group.loading = false;
      notifyListeners();
    }
  }

  Future<void> stopDaemon(ConnectionGroup group) async {
    _ensureEditable(group);
    final path = group.lastDaemonStatus?.executable;
    final profile = group.profile;
    if (!profile.remote || !group.connected) {
      throw StateError('Connect to the remote daemon before stopping it.');
    }
    group.loading = true;
    group.daemonStopped = true;
    group.statusRetry?.cancel();
    group.statusRetry = null;
    notifyListeners();
    final setup = SshSetup(
      profile.sshTarget,
      profile.port,
      compress: profile.compressSsh,
      transporter: connectionFactory?.call(profile).sshTransporter,
    );
    try {
      await _saveConnections(connections);
      await setup.stopDaemon(
        path == null || path.isEmpty ? profile.executable : path,
      );
    } catch (_) {
      group.daemonStopped = false;
      await _saveConnections(connections);
      rethrow;
    } finally {
      try {
        await setup.transporter.close();
        if (group.daemonStopped) {
          await _disconnect(group);
          group.connection = null;
          group.updates = null;
          group.listing = null;
          group.error = null;
        }
      } finally {
        group.loading = false;
        notifyListeners();
      }
    }
  }

  Future<DaemonLifecycleStatus> uninstallDaemon(ConnectionGroup group) async {
    _ensureEditable(group);
    final connection = group.connection;
    if (!group.connected || connection == null) {
      throw StateError('Connect to the daemon before uninstalling it.');
    }
    group.loading = true;
    group.daemonStopped = true;
    notifyListeners();
    try {
      try {
        await _saveConnections(connections);
      } catch (_) {
        group.daemonStopped = false;
        rethrow;
      }
      late DaemonLifecycleStatus status;
      try {
        status = await connection.client.uninstallDaemon(
          Empty(),
          options: CallOptions(timeout: const Duration(seconds: 30)),
        );
      } catch (_) {
        group.daemonStopped = false;
        await _saveConnections(connections);
        rethrow;
      }
      try {
        await _disconnect(group);
      } finally {
        group.connection = null;
        group.updates = null;
        group.listing = null;
        group.error = null;
        group.daemonIssue = null;
      }
      return status;
    } finally {
      group.loading = false;
      notifyListeners();
    }
  }

  Future<void> startDaemon(ConnectionGroup group) async {
    _ensureEditable(group);
    if (!group.enabled || !group.daemonStopped) return;
    group.daemonStopped = false;
    try {
      await _saveConnections(connections);
    } catch (_) {
      group.daemonStopped = true;
      rethrow;
    }
    await refresh(group);
  }

  Future<void> restartDaemon(
    ConnectionGroup group,
    void Function(String) onProgress, {
    bool force = false,
  }) async {
    if (!group.enabled ||
        group.daemonStopped ||
        group.loading ||
        _closing ||
        !connections.contains(group)) {
      throw StateError('Wait for the connection to finish updating.');
    }
    group.loading = true;
    notifyListeners();
    try {
      await group.updates?.cancel();
      group.updates = null;
      await group.profile.restartDaemon(
        onProgress,
        force: force,
        transporter: connectionFactory?.call(group.profile).sshTransporter,
      );
    } finally {
      group.loading = false;
      await refresh(group);
    }
  }

  Future<void> refresh(ConnectionGroup group) async {
    if (!group.enabled ||
        group.daemonStopped ||
        group.loading ||
        _closing ||
        !connections.contains(group))
      return;
    group.statusRetry?.cancel();
    group.statusRetry = null;
    group.loading = true;
    final recovering = group.error != null || group.updates == null;
    group.error = null;
    group.daemonIssue = null;
    notifyListeners();
    final connection = group.connection ?? _connection(group.profile);
    try {
      if (group.connection != null && recovering) {
        await connection.recoverDaemon();
        await connection.checkCompatibility();
      }
      var version = group.listingVersion;
      var listing = group.connection == null
          ? await connection.connect()
          : await connection.list();
      if (_closing || !connections.contains(group)) {
        await connection.close();
        return;
      }
      group.connection = connection;
      group.updates ??= _watch(group, connection);
      while (!_closing && group.listingVersion != version) {
        version = group.listingVersion;
        listing = await connection.list();
      }
      if (!_closing) group.listing = listing;
    } catch (error) {
      group.daemonIssue = error is DaemonConnectionIssue ? error.kind : null;
      group.error = [error.toString(), ?connection.relayError].join('\n');
      if (group.connection == null) await connection.close();
      if (group.daemonIssue == DaemonIssue.sshTimeout ||
          group.daemonIssue == DaemonIssue.unresponsive ||
          (error is GrpcError &&
              (error.code == StatusCode.deadlineExceeded ||
                  error.code == StatusCode.unavailable ||
                  error.code == StatusCode.unknown))) {
        _retryStatus(group);
      }
    } finally {
      group.lastDaemonStatus =
          connection.reportedStatus ?? group.lastDaemonStatus;
      group.loading = false;
      if (!_closing) notifyListeners();
    }
  }

  void _retryStatus(ConnectionGroup group) {
    if (!group.enabled ||
        group.daemonStopped ||
        _closing ||
        !connections.contains(group) ||
        group.statusRetry != null)
      return;
    group.statusRetry = Timer(const Duration(seconds: 5), () {
      group.statusRetry = null;
      unawaited(refresh(group));
    });
  }

  StreamSubscription<ChangeNotice> _watch(
    ConnectionGroup group,
    DaemonConnection connection,
  ) {
    void disconnected(String message) {
      group.updates = null;
      if (!group.enabled ||
          group.daemonStopped ||
          _closing ||
          !connections.contains(group))
        return;
      group.error = message;
      notifyListeners();
    }

    return connection.client
        .watchChanges(Empty())
        .listen(
          (_) {
            if (_closing) return;
            group.listingVersion++;
            if (!group.loading) unawaited(refresh(group));
          },
          onError: (Object error) {
            if (error is GrpcError && error.code == StatusCode.unimplemented) {
              disconnected(
                'The running daemon does not support live status. '
                'Update the daemon executable, then run '
                '${connection.restartCommand} and reconnect.',
              );
            } else {
              disconnected('Live status unavailable: $error');
              _retryStatus(group);
            }
          },
          onDone: () {
            disconnected('Connection closed');
            _retryStatus(group);
          },
          cancelOnError: true,
        );
  }

  Future<void> refreshConnection(DaemonConnection connection) async {
    final group = connections
        .where((group) => group.connection == connection)
        .firstOrNull;
    if (group != null) await refresh(group);
  }

  Map<String, dynamic>? dockLayout(String workspaceId) => _layouts[workspaceId];

  void saveDockLayout(String workspaceId, Map<String, dynamic>? layout) {
    if (layout == null) {
      _layouts.remove(workspaceId);
    } else {
      _layouts[workspaceId] = layout;
    }
    final file = _layoutFile;
    if (file == null) return;
    _layoutWrite = _layoutWrite
        .then((_) async {
          await file.parent.create(recursive: true);
          final temporary = await File('${file.path}.tmp')
              .writeAsString(jsonEncode(_layouts));
          await temporary.rename(file.path);
        })
        .catchError((Object error) {
          debugPrint('Could not save dock layouts: $error');
        });
  }

  Future<void> closeConnections() async {
    _closing = true;
    for (final group in connections) {
      group.statusRetry?.cancel();
    }
    await Future.wait(
      connections.map((group) async => group.updates?.cancel()),
    );
    await _layoutWrite;
    await Future.wait(
      connections.map((group) async => group.connection?.close()),
    );
  }

  Future<void> selectGlobalTheme(String presetId) async {
    await _themeStore.selectGlobalTheme(presetId);
    notifyListeners();
  }

  Future<void> updateGlobalAppearance(
    TerminalAppearanceProfile appearance,
  ) async {
    await _themeStore.updateGlobalAppearance(appearance);
    notifyListeners();
  }
}
