import 'dart:async';
import 'dart:convert';

import 'package:dock_panel/dock_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';

import '../../app_log.dart';
import '../../app_state.dart';
import '../../daemon/connection.dart';
import '../../daemon/generated/terminal.pbgrpc.dart' as rpc;

import 'package:grpc/grpc.dart' show CallOptions, GrpcError, StatusCode;

import '../../window_navigator.dart';
import '../../theme_presets.dart';
import '../components/app_context_menu.dart';
import '../components/terminal_theme_gallery.dart';
import 'file_browser_pane.dart';
import 'resource_monitor_pane.dart';
import 'session_tools.dart';
import 'terminal_pane.dart';

class TerminalWorkspacePage extends ConsumerStatefulWidget {
  const TerminalWorkspacePage({super.key, required this.workspace});

  final DaemonWorkspace workspace;

  @override
  ConsumerState<TerminalWorkspacePage> createState() =>
      _TerminalWorkspacePageState();
}

class _TerminalWorkspacePageState extends ConsumerState<TerminalWorkspacePage> {
  late final AppState _appState;
  final _sessions = <String, rpc.SessionInfo>{};
  bool _creating = false;
  String? _error;
  late final DockManager _dockManager;
  final _changingRun = <String>{};
  final _runVersions = <String, int>{};

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    _dockManager = ref.read(dockManagerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initializeWorkspace();
    });
  }

  void _initializeWorkspace() {
    _sessions.addEntries(
      widget.workspace.sessions.map(
        (session) => MapEntry(_panelId(session), session),
      ),
    );
    final panels = [_welcomePanel(), ..._sessions.values.map(_terminalPanel)];
    for (final panel in [
      ...panels,
      _resourceMonitorPanel(),
      _fileBrowserPanel(),
    ]) {
      _dockManager.registerPanel(panel);
    }
    if (_appState.dockLayout(widget.workspace.id) case final layout?) {
      _dockManager.restoreLayout(layout);
    }
    for (final panel in panels) {
      if (!_dockManager.containsPanel(panel.id)) _dockManager.addPanel(panel);
    }
    _dockManager.setLayoutChangeListener(
      (layout) => _appState.saveDockLayout(widget.workspace.id, layout),
    );
  }

  String _panelId(rpc.SessionInfo session) => 'session:${session.id}';

  DockPanel _terminalPanel(rpc.SessionInfo session) {
    final id = _panelId(session);
    final version = _runVersions[id] ?? 0;
    final theme = _sessionTheme(session);
    return DockPanel(
      id: id,
      title: session.session.name,
      icon: Icons.terminal,
      closable: true,
      onClose: () => _deleteTerminal(id),
      builder: (_) => TerminalPane(
        key: ValueKey((id, version)),
        initiallyRunning: session.running,
        themePreset: theme,
        onRunningChanged: (running) {
          if ((_runVersions[id] ?? 0) != version || session.running == running)
            return;
          session.running = running;
          unawaited(_appState.refreshConnection(widget.workspace.connection));
        },
        connection: widget.workspace.connection,
        session: session.session,
      ),
    );
  }

  static Map<String, dynamic> _metadata(rpc.SessionInfo session) =>
      session.metadata.json.isEmpty
      ? <String, dynamic>{}
      : jsonDecode(session.metadata.json) as Map<String, dynamic>;

  TerminalThemePreset? _sessionTheme(rpc.SessionInfo session) {
    try {
      final palette = _metadata(session)['terminalTheme'];
      return palette is Map<String, dynamic>
          ? TerminalThemePreset.fromJson(palette)
          : null;
    } catch (error) {
      appLog(
        AppLogTag.error,
        'Invalid theme for ${session.session.name}: $error',
      );
      return null;
    }
  }

  Future<void> _setSessionTheme(String panelId, {bool reset = false}) async {
    final session = _sessions[panelId];
    if (session == null || !_changingRun.add(panelId)) return;
    final connection = widget.workspace.connection;
    try {
      TerminalThemePreset? preset;
      if (!reset) {
        preset = await showTerminalThemeGallery(
          context,
          presets: _appState.themePresets,
          selectedPresetId:
              _sessionTheme(session)?.id ?? _appState.globalThemeId,
        );
        if (preset == null || !mounted) return;
      }
      final listing = await connection.list();
      final latest = listing.sessions
          .where(
            (entry) =>
                entry.id == session.id &&
                entry.session.workspace == session.session.workspace,
          )
          .firstOrNull;
      if (latest == null)
        throw StateError('The terminal session no longer exists.');
      if (!mounted) return;
      final metadata = _metadata(latest);
      if (preset == null) {
        metadata.remove('terminalTheme');
      } else {
        metadata['terminalTheme'] = preset.toJson();
      }
      final encoded = rpc.ProfileMetadata(json: jsonEncode(metadata));
      await connection.client.updateSessionMetadata(
        rpc.UpdateSessionMetadataRequest(
          session: latest.session,
          metadata: encoded,
        ),
        options: CallOptions(timeout: const Duration(seconds: 8)),
      );
      if (!mounted) return;
      session.metadata = encoded;
      _dockManager.updatePanel(_terminalPanel(session));
      unawaited(_appState.refreshConnection(connection));
      setState(() => _error = null);
    } catch (error) {
      appLog(AppLogTag.error, 'Could not save terminal theme: $error');
      if (mounted)
        setState(() => _error = 'Could not save terminal theme: $error');
    } finally {
      _changingRun.remove(panelId);
    }
  }

  Future<void> _addTerminal() async {
    if (_creating) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final session = await _createNamedTerminal();
      if (!mounted) return;
      session.running = true;
      _sessions[_panelId(session)] = session;
      _dockManager.addPanel(_terminalPanel(session));
      unawaited(_appState.refreshConnection(widget.workspace.connection));
    } catch (error) {
      appLog(AppLogTag.error, 'Could not create terminal: $error');
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<rpc.SessionInfo> _createNamedTerminal() async {
    final connection = widget.workspace.connection;
    final workspace = widget.workspace.name;
    final reserved = {
      for (final entry in _sessions.values) ...[entry.session.name, entry.id],
    };
    var number = 1;
    for (var attempt = 0; ; attempt++) {
      while (reserved.contains('Terminal $number')) {
        number++;
      }
      try {
        return await connection.client.create(
          rpc.CreateSession(
            session: rpc.SessionRef(
              workspace: workspace,
              name: 'Terminal $number',
            ),
          ),
          options: CallOptions(timeout: const Duration(seconds: 8)),
        );
      } on GrpcError catch (error) {
        if (error.code != StatusCode.alreadyExists || attempt >= 2) rethrow;
        final listing = await connection.list();
        reserved.addAll([
          for (final entry in listing.sessions)
            if (entry.session.workspace == workspace) ...[
              entry.session.name,
              entry.id,
            ],
        ]);
        number++;
      }
    }
  }

  Future<void> _changeRun(String panelId, bool restart) async {
    final session = _sessions[panelId];
    if (session == null || !_changingRun.add(panelId)) return;
    setState(() => _error = null);
    try {
      final client = widget.workspace.connection.client;
      final options = CallOptions(timeout: const Duration(seconds: 10));
      if (restart) {
        await client.restartSession(session.session, options: options);
      } else {
        await client.stopSession(session.session, options: options);
      }
      if (!mounted) return;
      session.running = restart;
      _runVersions.update(panelId, (version) => version + 1, ifAbsent: () => 1);
      if (_dockManager.containsPanel(panelId)) {
        _dockManager.updatePanel(_terminalPanel(session));
      }
      unawaited(_appState.refreshConnection(widget.workspace.connection));
    } catch (error) {
      appLog(AppLogTag.error, 'Could not change terminal state: $error');
      if (mounted) setState(() => _error = '$error');
    } finally {
      _changingRun.remove(panelId);
    }
  }

  Future<void> _renameTerminal(String panelId, rpc.SessionInfo session) async {
    final name = await showMacosSheet<String>(
      context: context,
      builder: (_) => SessionNameSheet(initialName: session.session.name),
    );
    if (!mounted ||
        name == null ||
        name == session.session.name ||
        !_changingRun.add(panelId)) {
      return;
    }
    try {
      final renamed = await widget.workspace.connection.client.renameSession(
        rpc.RenameSessionRequest(session: session.session, newName: name),
        options: CallOptions(timeout: const Duration(seconds: 10)),
      );
      if (!mounted) return;
      _sessions[panelId] = renamed;
      _dockManager.updatePanel(_terminalPanel(renamed));
      unawaited(_appState.refreshConnection(widget.workspace.connection));
      setState(() => _error = null);
    } catch (error) {
      appLog(AppLogTag.error, 'Could not rename terminal: $error');
      if (mounted) {
        setState(
          () => _error =
              error is GrpcError && error.code == StatusCode.unimplemented
              ? 'Update and restart the daemon to rename terminals.'
              : '$error',
        );
      }
    } finally {
      _changingRun.remove(panelId);
    }
  }

  Future<void> _deleteTerminal(String panelId) async {
    final session = _sessions[panelId];
    if (session == null || !_changingRun.add(panelId)) return;
    setState(() => _error = null);
    final connection = widget.workspace.connection;
    try {
      await connection.client.remove(
        session.session,
        options: CallOptions(timeout: const Duration(seconds: 10)),
      );
      if (!mounted) return;
      _sessions.remove(panelId);
      _runVersions.remove(panelId);
      _dockManager.removePanel(panelId);
      _dockManager.unregisterPanel(panelId);
      unawaited(_appState.refreshConnection(connection));
    } catch (error) {
      appLog(AppLogTag.error, 'Could not delete terminal: $error');
      if (mounted) {
        setState(
          () => _error = 'Could not delete ${session.session.name}: $error',
        );
      }
    } finally {
      _changingRun.remove(panelId);
    }
  }

  void _showTabMenu(String panelId, Offset globalPosition) {
    final session = _sessions[panelId];
    if (session == null || _changingRun.contains(panelId)) return;
    showAppContextMenu(
      context,
      globalPosition: globalPosition,
      actions: [
        AppContextMenuAction(
          label: 'Rename',
          onSelected: () => _renameTerminal(panelId, session),
        ),
        AppContextMenuAction(
          label: 'Edit',
          onSelected: () => editSessionProfile(
            context,
            widget.workspace.connection.client,
            session.session,
          ),
        ),
        AppContextMenuAction(
          label: 'Color theme…',
          onSelected: () => _setSessionTheme(panelId),
        ),
        if (_sessionTheme(session) != null)
          AppContextMenuAction(
            label: 'Use global theme',
            onSelected: () => _setSessionTheme(panelId, reset: true),
          ),
        AppContextMenuAction(
          label: 'Restart terminal',
          onSelected: () => _changeRun(panelId, true),
        ),
        AppContextMenuAction(
          label: 'Stop terminal',
          onSelected: () => _changeRun(panelId, false),
        ),
        AppContextMenuAction(
          label: 'Delete session',
          onSelected: () => _deleteTerminal(panelId),
        ),
      ],
    );
  }

  DockPanel _welcomePanel() {
    return DockPanel(
      id: 'welcome',
      title: 'Welcome',
      icon: Icons.waving_hand_outlined,
      closable: false,
      builder: (_) => _WelcomePanel(
        onPressed: _addTerminal,
        onOpenResourceMonitor: () => _openTool(_resourceMonitorPanel()),
        onOpenFileBrowser: () => _openTool(_fileBrowserPanel()),
        onBackToLauncher: () => WindowNavigator.of(context).openDefault(),
      ),
    );
  }

  DockPanel _resourceMonitorPanel() => DockPanel(
    id: 'resource-monitor',
    title: 'Resource monitor',
    icon: Icons.monitor_heart_outlined,
    onClose: () => _dockManager.removePanel('resource-monitor'),
    builder: (_) =>
        ResourceMonitorPane(client: widget.workspace.connection.monitor),
  );

  DockPanel _fileBrowserPanel() => DockPanel(
    id: 'file-browser',
    title: 'File browser',
    icon: Icons.folder_outlined,
    onClose: () => _dockManager.removePanel('file-browser'),
    builder: (_) => FileBrowserPane(client: widget.workspace.connection.files),
  );

  void _openTool(DockPanel panel) {
    if (!_dockManager.activatePanel(panel.id)) _dockManager.addPanel(panel);
  }

  @override
  void dispose() {
    _dockManager.setLayoutChangeListener(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MacosTheme.of(context).canvasColor,
      body: Column(
        children: [
          if (_error case final error?) SelectableText(error),
          Expanded(
            child: DockTheme(
              data: DockThemeData(
                backgroundColor: const Color.fromRGBO(18, 19, 20, 1),
                tabBarColor: MacosTheme.of(context).canvasColor,
                activeTabColor: const Color.fromRGBO(18, 19, 20, 1),
                inactiveTabColor: Colors.transparent,
                dividerColor: MacosTheme.of(context).dividerColor,
                tabTextColor: const Color(0xffb8c0cc),
                activeTabTextColor: Colors.white,
                dividerThickness: 8,
                tabHeight: 34,
                borderRadius: BorderRadius.circular(8),
                tabShape: DockTabShape.pill,
                tabPadding: const EdgeInsets.only(left: 14, top: 0, right: 14),
                headerContentBuilder:
                    (
                      context,
                      panel,
                      index,
                      isActive,
                      icon,
                      title,
                      textColor,
                      onTap,
                      onClose,
                    ) {
                      return _WorkspaceTabHeaderContent(
                        panel: panel,
                        icon: icon,
                        title: title,
                        textColor: textColor,
                        onClose: onClose,
                        onMenuRequested: _sessions.containsKey(panel.id)
                            ? (position) => _showTabMenu(panel.id, position)
                            : null,
                      );
                    },
              ),
              child: Padding(
                padding: EdgeInsetsGeometry.all(8),
                child: const DockArea(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceTabHeaderContent extends StatelessWidget {
  const _WorkspaceTabHeaderContent({
    required this.panel,
    required this.icon,
    required this.title,
    required this.textColor,
    required this.onClose,
    this.onMenuRequested,
  });

  final DockPanel panel;
  final IconData? icon;
  final String title;
  final Color textColor;
  final VoidCallback? onClose;
  final ValueChanged<Offset>? onMenuRequested;

  @override
  Widget build(BuildContext context) {
    final onMenuRequested = this.onMenuRequested;
    return GestureDetector(
      onSecondaryTapDown: onMenuRequested == null
          ? null
          : (details) => onMenuRequested(details.globalPosition),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 6),
          ],
          Text(title, style: TextStyle(color: textColor, fontSize: 12)),
          if (onMenuRequested != null)
            _TabMenuButton(onPressedAt: onMenuRequested, color: textColor),
          if (panel.closable && onClose != null) ...[
            // const SizedBox(width: 6),
            GestureDetector(
              onTap: onClose,
              child: Icon(
                Icons.close,
                size: 14,
                color: textColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TabMenuButton extends StatelessWidget {
  const _TabMenuButton({required this.onPressedAt, required this.color});
  final ValueChanged<Offset> onPressedAt;
  final Color color;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (details) => onPressedAt(details.globalPosition),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Icon(
        Icons.more_vert,
        size: 16,
        color: color.withValues(alpha: 0.7),
      ),
    ),
  );
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({
    required this.onPressed,
    required this.onOpenResourceMonitor,
    required this.onOpenFileBrowser,
    required this.onBackToLauncher,
  });

  final VoidCallback onPressed;
  final VoidCallback onOpenResourceMonitor;
  final VoidCallback onOpenFileBrowser;
  final VoidCallback onBackToLauncher;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onPressed,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 16),
                  SizedBox(width: 6),
                  Text('New terminal'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onOpenResourceMonitor,
              child: const Text('Resource monitor'),
            ),
            const SizedBox(height: 12),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onOpenFileBrowser,
              child: const Text('File browser'),
            ),
            const SizedBox(height: 12),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onBackToLauncher,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.home_outlined, size: 16),
                  SizedBox(width: 6),
                  Text('Back to launcher'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
