import 'dart:async';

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
import '../components/app_context_menu.dart';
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
    for (final panel in panels) {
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
    return DockPanel(
      id: id,
      title: session.session.name,
      icon: Icons.terminal,
      closable: true,
      onClose: () => _dockManager.removePanel(id),
      builder: (_) => TerminalPane(
        key: ValueKey((id, version)),
        initiallyRunning: session.running,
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

  Future<void> _addTerminal() async {
    if (_creating) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final names = _sessions.values.map((entry) => entry.session.name).toSet();
      var number = 1;
      while (names.contains('Terminal $number')) {
        number++;
      }
      final session = await widget.workspace.connection.client.create(
        rpc.CreateSession(
          session: rpc.SessionRef(
            workspace: widget.workspace.name,
            name: 'Terminal $number',
          ),
        ),
        options: CallOptions(timeout: const Duration(seconds: 8)),
      );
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
          label: 'Restart terminal',
          onSelected: () => _changeRun(panelId, true),
        ),
        AppContextMenuAction(
          label: 'Stop terminal',
          onSelected: () => _changeRun(panelId, false),
        ),
        AppContextMenuAction(
          label: 'Close',
          onSelected: () => _dockManager.removePanel(panelId),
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
        onBackToLauncher: () => WindowNavigator.of(context).openDefault(),
      ),
    );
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
          if (_error case final error?) Text(error),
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
                        onMenuRequested: (position) =>
                            _showTabMenu(panel.id, position),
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
    required this.onMenuRequested,
  });

  final DockPanel panel;
  final IconData? icon;
  final String title;
  final Color textColor;
  final VoidCallback? onClose;
  final ValueChanged<Offset> onMenuRequested;

  @override
  Widget build(BuildContext context) {
    final isWelcomePanel = panel.id == 'welcome';
    return GestureDetector(
      onSecondaryTapDown: isWelcomePanel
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
          if (!isWelcomePanel) ...[
            // const SizedBox(width: 2),
            _TabMenuButton(onPressedAt: onMenuRequested, color: textColor),
          ],
          if (!isWelcomePanel && onClose != null) ...[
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
    required this.onBackToLauncher,
  });

  final VoidCallback onPressed;
  final VoidCallback onBackToLauncher;

  @override
  Widget build(BuildContext context) {
    return Center(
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
    );
  }
}
