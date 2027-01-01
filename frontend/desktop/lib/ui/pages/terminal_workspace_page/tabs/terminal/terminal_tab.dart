import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:grpc/grpc.dart' show CallOptions, GrpcError, StatusCode;
import 'package:macos_ui/macos_ui.dart';

import '../../../../../utils/app_log.dart';
import '../../../../../state/app_state.dart';
import '../../../../../daemon/connection.dart';
import '../../../../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../../../../../entities/terminal_theme_preset.dart';
import '../../../../widgets/app_context_menu.dart';
import 'session_tools.dart';
import 'terminal_pane.dart';
import '../../workspace_tab.dart';

class TerminalTab extends WorkspaceTab {
  TerminalTab({
    required this.session,
    required this.connection,
    required this.onChanged,
    required this.onRemoved,
    required this.reportError,
    required AppState appState,
  }) : _appState = appState;

  rpc.SessionInfo session;
  final DaemonConnection connection;
  final VoidCallback onChanged;
  final VoidCallback onRemoved;
  final ValueChanged<String?> reportError;
  final AppState _appState;
  int _runVersion = 0;
  bool _busy = false;

  @override
  String get id => 'session:${session.id}';
  @override
  String get title => session.session.name;
  @override
  IconData get icon => Icons.terminal;
  @override
  bool get hasContextMenu => true;

  @override
  Widget buildContent(BuildContext context) {
    final version = _runVersion;
    final current = session;
    return TerminalPane(
      key: ValueKey((id, version)),
      initiallyRunning: current.running,
      themePreset: _sessionTheme(current),
      onRunningChanged: (running) {
        if (_runVersion != version ||
            session != current ||
            current.running == running)
          return;
        current.running = running;
        _refresh();
      },
      connection: connection,
      session: current.session,
    );
  }

  @override
  void close(BuildContext context, VoidCallback remove) =>
      unawaited(_deleteTerminal(context));

  void _refresh() => unawaited(_appState.refreshConnection(connection));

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

  Future<void> _changeRun(BuildContext context, bool restart) async {
    if (_busy) return;
    _busy = true;
    reportError(null);
    try {
      final client = connection.client;
      final options = CallOptions(timeout: const Duration(seconds: 10));
      if (restart) {
        await client.restartSession(session.session, options: options);
      } else {
        await client.stopSession(session.session, options: options);
      }
      if (!context.mounted) return;
      session.running = restart;
      _runVersion++;
      onChanged();
      _refresh();
    } catch (error) {
      appLog(AppLogTag.error, 'Could not change terminal state: $error');
      if (context.mounted) reportError('$error');
    } finally {
      _busy = false;
    }
  }

  Future<void> _deleteTerminal(BuildContext context) async {
    if (_busy) return;
    _busy = true;
    reportError(null);
    try {
      await connection.client.remove(
        session.session,
        options: CallOptions(timeout: const Duration(seconds: 10)),
      );
      if (!context.mounted) return;
      onRemoved();
      _refresh();
    } catch (error) {
      appLog(AppLogTag.error, 'Could not delete terminal: $error');
      if (context.mounted) {
        reportError('Could not delete ${session.session.name}: $error');
      }
    } finally {
      _busy = false;
    }
  }

  @override
  List<AppContextMenuAction> buildContextMenu(BuildContext context) => _busy
      ? const []
      : [
          AppContextMenuAction(
            label: 'Edit…',
            icon: Icons.edit_outlined,
            onSelected: () => _editTerminal(context),
          ),
          AppContextMenuAction(
            label: session.running ? 'Restart terminal' : 'Start terminal',
            icon: session.running ? Icons.refresh : Icons.play_arrow,
            onSelected: () => _changeRun(context, true),
          ),
          AppContextMenuAction(
            label: 'Stop terminal',
            icon: Icons.stop_outlined,
            enabled: session.running,
            onSelected: () => _changeRun(context, false),
          ),
          AppContextMenuAction(
            label: 'Delete session…',
            icon: Icons.delete_outline,
            destructive: true,
            onSelected: () =>
                _confirmDeleteTerminal(context, session.session.name),
          ),
        ];

  Future<void> _confirmDeleteTerminal(BuildContext context, String name) async {
    final confirmed = await showMacosAlertDialog<bool>(
      context: context,
      builder: (context) => MacosAlertDialog(
        appIcon: const MacosIcon(Icons.delete_outline, size: 36),
        title: Text('Delete $name?'),
        message: const Text(
          'This stops the terminal and removes its saved session.',
        ),
        secondaryButton: PushButton(
          controlSize: ControlSize.large,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        primaryButton: PushButton(
          controlSize: ControlSize.large,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ),
    );
    if (context.mounted && confirmed == true) await _deleteTerminal(context);
  }

  Future<void> _editTerminal(BuildContext context) async {
    if (_busy) return;
    _busy = true;
    try {
      await editSessionProfile(
        context,
        connection.client,
        session,
        presets: _appState.themePresets,
        theme: _sessionTheme(session),
        globalThemeId: _appState.globalThemeId,
        appearance: _appState.globalAppearance,
        onUpdated: (updated) {
          if (!context.mounted) return;
          session = updated;
          onChanged();
          _refresh();
        },
      );
    } finally {
      _busy = false;
    }
  }
}

Future<rpc.SessionInfo> createNamedTerminal(
  DaemonWorkspace target,
  Iterable<TerminalTab> tabs,
) async {
  final connection = target.connection;
  final workspace = target.name;
  final reserved = {
    for (final tab in tabs) ...[tab.title, tab.session.id],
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
