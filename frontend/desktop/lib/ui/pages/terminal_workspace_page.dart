import 'dart:async';

import 'package:dock_panel/dock_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';

import '../../utils/app_log.dart';
import '../../state/app_state.dart';
import '../../daemon/connection.dart';
import '../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../window_navigator.dart';
import '../widgets/app_context_menu.dart';
import 'terminal_workspace_page/tabs/file_browser/file_browser_tab.dart';
import 'terminal_workspace_page/tabs/resource_monitor/resource_monitor_tab.dart';
import 'terminal_workspace_page/tabs/terminal/terminal_tab.dart';
import 'terminal_workspace_page/tabs/welcome_tab.dart';
import 'terminal_workspace_page/workspace_tab.dart';

class TerminalWorkspacePage extends ConsumerStatefulWidget {
  const TerminalWorkspacePage({super.key, required this.workspace});

  final DaemonWorkspace workspace;

  @override
  ConsumerState<TerminalWorkspacePage> createState() =>
      _TerminalWorkspacePageState();
}

class _TerminalWorkspacePageState extends ConsumerState<TerminalWorkspacePage> {
  late final AppState _appState;
  final _tabs = <String, WorkspaceTab>{};
  bool _creating = false;
  String? _error;
  late final DockManager _dockManager;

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
    final monitor = ResourceMonitorTab(widget.workspace.connection);
    final files = FileBrowserTab(widget.workspace.connection);
    final initial = [
      WelcomeTab(
        onPressed: _addTerminal,
        onOpenResourceMonitor: () => _openTab(monitor),
        onOpenFileBrowser: () => _openTab(files),
        onBackToLauncher: () => WindowNavigator.of(context).openDefault(),
      ),
      ...widget.workspace.sessions.map(_terminalTab),
    ];
    // Register available tabs before restoring saved panel IDs.
    for (final tab in [...initial, monitor, files]) {
      _tabs[tab.id] = tab;
      _dockManager.registerPanel(_panel(tab));
    }
    if (_appState.dockLayout(widget.workspace.id) case final layout?) {
      _dockManager.restoreLayout(layout);
    }
    for (final tab in initial) {
      if (!_dockManager.containsPanel(tab.id))
        _dockManager.addPanel(_panel(tab));
    }
    _dockManager.setLayoutChangeListener(
      (layout) => _appState.saveDockLayout(widget.workspace.id, layout),
    );
  }

  DockPanel _panel(WorkspaceTab tab) => tab.buildPanel(
    () => tab.close(context, () => _dockManager.removePanel(tab.id)),
  );

  TerminalTab _terminalTab(rpc.SessionInfo session) {
    late final TerminalTab tab;
    tab = TerminalTab(
      session: session,
      connection: widget.workspace.connection,
      appState: _appState,
      onChanged: () {
        if (_dockManager.containsPanel(tab.id))
          _dockManager.updatePanel(_panel(tab));
      },
      onRemoved: () {
        _tabs.remove(tab.id);
        _dockManager.removePanel(tab.id);
        _dockManager.unregisterPanel(tab.id);
      },
      reportError: (error) {
        if (mounted) setState(() => _error = error);
      },
    );
    return tab;
  }

  void _openTab(WorkspaceTab tab) {
    if (!_dockManager.activatePanel(tab.id)) _dockManager.addPanel(_panel(tab));
  }

  Future<void> _addTerminal({String? groupId}) async {
    if (_creating) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final session = await createNamedTerminal(
        widget.workspace,
        _tabs.values.whereType<TerminalTab>(),
      );
      if (!mounted) return;
      session.running = true;
      final tab = _terminalTab(session);
      _tabs[tab.id] = tab;
      final panel = _panel(tab);
      _dockManager.addPanel(panel, targetGroupId: groupId);
      if (!_dockManager.containsPanel(panel.id)) {
        _dockManager.addPanel(panel);
      }
      unawaited(_appState.refreshConnection(widget.workspace.connection));
    } catch (error) {
      appLog(AppLogTag.error, 'Could not create terminal: $error');
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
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
                tabShape: DockTabShape.rounded,
                onAddTab: (groupId) =>
                    unawaited(_addTerminal(groupId: groupId)),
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
                      final tab = _tabs[panel.id];
                      return _WorkspaceTabHeaderContent(
                        panel: panel,
                        icon: icon,
                        title: title,
                        textColor: textColor,
                        onClose: onClose,
                        onMenuRequested: tab != null && tab.hasContextMenu
                            ? (position) {
                                final actions = tab.buildContextMenu(
                                  this.context,
                                );
                                if (actions.isNotEmpty) {
                                  showAppContextMenu(
                                    context,
                                    globalPosition: position,
                                    actions: actions,
                                  );
                                }
                              }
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
