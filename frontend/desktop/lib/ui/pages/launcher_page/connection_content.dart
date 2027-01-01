import 'package:material_ui/material_ui.dart' show Icons, SelectableText;

import 'package:flutter/widgets.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';

import '../../../state/app_state.dart';
import '../../../daemon/workspace_actions.dart';
import '../../../daemon/connection.dart';
import '../../../daemon/ssh_setup.dart';
import '../../widgets/app_context_menu.dart';
import 'connection_status_dot.dart';
import 'host_os_icon.dart';
import '../../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../../widgets/sectioned_dialog.dart';
import 'connection_details.dart';
import 'connection_editor.dart';
import 'mobile_access_dialog.dart';
import '../terminal_workspace_page/tabs/file_browser/file_browser_pane.dart';
import '../terminal_workspace_page/tabs/resource_monitor/resource_monitor_pane.dart';
import 'launcher_system_overview.dart';
import '../../widgets/launcher_controls.dart';
import '../../widgets/name_dialog.dart';

import 'package:grpc/grpc.dart' show CallOptions;

class ConnectionContent extends StatefulWidget {
  const ConnectionContent({
    super.key,
    required this.onOpen,
    required this.group,
    required this.onConnectionSaved,
    required this.showOverview,
    required this.compactRows,
  });
  final ValueChanged<DaemonWorkspace> onOpen;
  final ConnectionGroup group;
  final ValueChanged<String> onConnectionSaved;
  final bool showOverview;
  final bool compactRows;

  @override
  State<ConnectionContent> createState() => _ConnectionContentState();
}

class _ConnectionContentState extends State<ConnectionContent> {
  final _busy = <ConnectionGroup>{};

  final _search = TextEditingController();
  var _filter = _WorkspaceFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = MacosTheme.of(context);
    final group = widget.group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: _workspaces(context, state, group),
            ),
          ),
        ),
        ColoredBox(
          color: launcherPanel,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                ConnectionStatusDot(status: group.status),
                const SizedBox(width: 7),
                ConnectionStatusColor(
                  status: group.status,
                  builder: (color) => Text(
                    group.connected ? 'Daemon running' : group.statusLabel,
                    style: theme.typography.caption2.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _workspaces(
    BuildContext context,
    AppState state,
    ConnectionGroup group,
  ) {
    final theme = MacosTheme.of(context);
    final available = _available(group);
    final query = _search.text.trim().toLowerCase();
    final workspaces = group.workspaces.where((workspace) {
      if (!workspace.name.toLowerCase().contains(query)) return false;
      return switch (_filter) {
        _WorkspaceFilter.all => true,
        _WorkspaceFilter.running => workspace.sessions.any(
          (session) => session.running,
        ),
        _WorkspaceFilter.idle => workspace.sessions.any(
          (session) => !session.running,
        ),
      };
    }).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(30, 18, 30, 24),
      children: [
        Row(
          children: [
            if (group.lastDaemonStatus?.operatingSystem case final os?
                when os.trim().isNotEmpty) ...[
              SizedBox(
                width: 42,
                child: Center(
                  child: HostOsIcon(
                    os,
                    size: 36,
                    color: theme.typography.title2.color,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConnectionStatusColor(
                    status: group.status,
                    builder: (color) => Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: group.profile.label),
                          TextSpan(
                            text: '  ·  ${group.statusLabel}',
                            style: theme.typography.caption1.copyWith(
                              color: color,
                            ),
                          ),
                        ],
                      ),
                      style: theme.typography.title2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (group.profile.remote)
                        group.profile.sshTarget
                      else
                        'Local default',
                      if (group.lastDaemonStatus case final status?)
                        if (status.operatingSystem.isNotEmpty)
                          '${status.operatingSystem} ${status.architecture}'
                              .trim(),
                      ?group.daemonVersionLabel,
                    ].join(' · '),
                    style: theme.typography.caption1,
                  ),
                ],
              ),
            ),
            if (group.enabled &&
                !available &&
                !group.loading &&
                !_busy.contains(group))
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: () => _connectionAction(context, state, group),
                child: Text(switch (group.daemonIssue) {
                  DaemonIssue.missing => 'Install daemon…',
                  DaemonIssue.versionMismatch => 'Update daemon…',
                  DaemonIssue.sshFailed => 'Edit connection…',
                  DaemonIssue.runningVersionMismatch => 'Restart daemon…',
                  DaemonIssue.unresponsive when group.profile.remote =>
                    'Recover daemon…',
                  _ => 'Retry',
                }),
              ),
            MacosTooltip(
              message: group.enabled ? 'Disconnect' : 'Connect',
              child: MacosIconButton(
                semanticLabel: group.enabled ? 'Disconnect' : 'Connect',
                icon: MacosIcon(
                  group.enabled ? Icons.link_off : CupertinoIcons.link,
                  size: 16,
                ),
                onPressed: group.loading || _busy.contains(group)
                    ? null
                    : () => _toggleConnection(state, group),
              ),
            ),
            ContextMenuButton(
              horizontal: true,
              onPressedAt: (position) => showAppContextMenu(
                context,
                globalPosition: position,
                actions: [
                  AppContextMenuAction(
                    label: 'Export to other device…',
                    icon: CupertinoIcons.device_phone_portrait,
                    onSelected: () => showMobileAccess(context, group.profile),
                  ),
                  AppContextMenuAction(
                    label: 'Connection details…',
                    icon: CupertinoIcons.info_circle,
                    onSelected: () => showConnectionDetails(context, group),
                  ),
                  if (group.enabled)
                    AppContextMenuAction(
                      label: 'Refresh connection',
                      icon: CupertinoIcons.arrow_clockwise,
                      onSelected: () =>
                          _connectionAction(context, state, group),
                    ),
                  AppContextMenuAction(
                    label: 'Edit connection…',
                    icon: CupertinoIcons.pencil,
                    onSelected: () => _add(context, state, group: group),
                  ),
                  AppContextMenuAction(
                    label: 'Delete connection…',
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onSelected: () => _deleteConnection(state, group),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (group.error case final error? when group.enabled)
          SelectableText(error),
        if (group.enabled && group.profile.forwards.isNotEmpty)
          ValueListenableBuilder<PortForwardingStatus>(
            valueListenable:
                group.connection?.forwardingStatus ??
                const AlwaysStoppedAnimation(PortForwardingStatus.disconnected),
            builder: (context, status, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(switch (status) {
                  PortForwardingStatus.disconnected =>
                    'Port forwarding disconnected',
                  PortForwardingStatus.connecting =>
                    'Connecting port forwards…',
                  PortForwardingStatus.retrying =>
                    'Port forwarding failed. Retrying…',
                  PortForwardingStatus.active => 'Port forwarding active',
                }, style: theme.typography.caption1),
                if (group.connection?.forwardingError case final error?)
                  SelectableText(error, style: theme.typography.caption1),
              ],
            ),
          ),
        if (group.connection case final connection? when group.connected) ...[
          const SizedBox(height: 16),
          if (widget.showOverview)
            LauncherSystemOverview(
              key: ObjectKey(connection),
              monitoring: connection.monitoring,
            ),
          Row(
            children: [
              Expanded(
                child: _toolButton(
                  context,
                  'Resource Monitor',
                  CupertinoIcons.waveform_path,
                  ResourceMonitorPane(monitoring: connection.monitoring),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _toolButton(
                  context,
                  'File Manager',
                  CupertinoIcons.folder,
                  FileBrowserPane(client: connection.files),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _launcherActionTile(
                  'Mobile Access',
                  CupertinoIcons.device_phone_portrait,
                  () => showMobileAccess(context, group.profile),
                ),
              ),
            ],
          ),
        ],
        if (!group.enabled) ...[
          const SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                Text(
                  'Connection is disabled',
                  style: theme.typography.headline,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Connect to load this connection’s workspaces.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                PushButton(
                  controlSize: ControlSize.regular,
                  onPressed: group.loading
                      ? null
                      : () => _toggleConnection(state, group),
                  child: const Text('Connect'),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Workspaces  ${group.workspaces.length}',
                  style: theme.typography.headline,
                ),
              ),
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: available ? () => _manage(state, group) : null,
                color: launcherBlue,
                child: const Text('+ New workspace'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: MacosSearchField(
                  controller: _search,
                  placeholder: 'Search workspaces',
                  placeholderStyle: const TextStyle(
                    color: Color(0xffb7b7b7),
                    fontSize: 12,
                  ),
                  decoration: BoxDecoration(
                    color: launcherSidebar,
                    border: Border.all(color: launcherBorder),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              MacosPopupButton<_WorkspaceFilter>(
                value: _filter,
                items: [
                  for (final filter in _WorkspaceFilter.values)
                    MacosPopupMenuItem(
                      value: filter,
                      child: Text(filter.label),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _filter = value ?? _WorkspaceFilter.all),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (workspaces.isEmpty && group.connected)
            Text(
              query.isNotEmpty || _filter != _WorkspaceFilter.all
                  ? 'No matching workspaces.'
                  : 'No workspaces yet.',
            ),
          if (workspaces.isNotEmpty)
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.canvasColor,
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                children: [
                  for (final (index, workspace) in workspaces.indexed) ...[
                    if (index > 0)
                      ColoredBox(
                        color: theme.dividerColor,
                        child: const SizedBox(
                          height: 1,
                          width: double.infinity,
                        ),
                      ),
                    _workspaceRow(context, state, group, workspace),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _toolButton(
    BuildContext context,
    String title,
    IconData icon,
    Widget pane,
  ) => _launcherActionTile(
    title,
    icon,
    () => showMacosSheet<void>(
      context: context,
      builder: (_) => SectionedDialog(
        title: title,
        sections: [DialogSection(title, [], body: pane)],
        actions: const [],
      ),
    ),
  );

  Widget _launcherActionTile(
    String title,
    IconData icon,
    VoidCallback onPressed,
  ) => DecoratedBox(
    decoration: BoxDecoration(
      color: launcherPanel,
      border: Border.all(color: launcherBorder),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Center(
      child: LauncherLink(title, icon: icon, onPressed: onPressed),
    ),
  );

  Widget _workspaceRow(
    BuildContext context,
    AppState state,
    ConnectionGroup group,
    DaemonWorkspace workspace,
  ) {
    final available = _available(group);
    final running = workspace.sessions
        .where((session) => session.running)
        .length;
    final total = workspace.sessions.length;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 8,
        vertical: widget.compactRows ? 1 : 5,
      ),
      child: Row(
        children: [
          Expanded(
            child: MacosListTile(
              leading: const MacosIcon(CupertinoIcons.square_stack, size: 16),
              title: Text(
                workspace.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              mouseCursor: available
                  ? SystemMouseCursors.click
                  : MouseCursor.defer,
              onClick: available
                  ? () => _open(state, group, workspace.name)
                  : null,
            ),
          ),
          for (var index = 0; index < total && index < 6; index++)
            Padding(
              padding: const EdgeInsets.only(right: 3),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: index < running
                      ? launcherGreen
                      : const Color(0xff535660),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const SizedBox(width: 4, height: 10),
              ),
            ),
          const SizedBox(width: 5),
          Text(
            '$running/$total running',
            style: MacosTheme.of(context).typography.caption1,
          ),
          const SizedBox(width: 8),
          LauncherLink(
            'Open',
            icon: CupertinoIcons.arrow_up_right,
            onPressed: available
                ? () => _open(state, group, workspace.name)
                : null,
          ),
          if (available)
            ContextMenuButton(
              horizontal: true,
              onPressedAt: (position) => showAppContextMenu(
                context,
                globalPosition: position,
                actions: [
                  AppContextMenuAction(
                    label: 'Rename workspace…',
                    icon: CupertinoIcons.pencil,
                    onSelected: () =>
                        _manage(state, group, workspace: workspace),
                  ),
                  AppContextMenuAction(
                    label: 'Duplicate workspace…',
                    icon: CupertinoIcons.square_on_square,
                    onSelected: () => _manage(
                      state,
                      group,
                      workspace: workspace,
                      duplicate: true,
                    ),
                  ),
                  AppContextMenuAction(
                    enabled: running < total,
                    label: 'Start all sessions',
                    icon: CupertinoIcons.play,
                    onSelected: () =>
                        _setWorkspaceRunning(state, group, workspace, true),
                  ),
                  AppContextMenuAction(
                    enabled: running > 0,
                    label: 'Stop all sessions',
                    icon: CupertinoIcons.stop,
                    onSelected: () =>
                        _setWorkspaceRunning(state, group, workspace, false),
                  ),
                  AppContextMenuAction(
                    label: 'Delete workspace…',
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onSelected: () => _manage(
                      state,
                      group,
                      workspace: workspace,
                      delete: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _setWorkspaceRunning(
    AppState state,
    ConnectionGroup group,
    DaemonWorkspace workspace,
    bool running,
  ) async {
    if (!_busy.add(group)) return;
    setState(() {});
    final errors = <String>[];
    try {
      final client = workspace.connection.client;
      final options = CallOptions(timeout: const Duration(seconds: 10));
      for (final session in workspace.sessions.where(
        (item) => item.running != running,
      )) {
        try {
          if (running) {
            await client.restartSession(session.session, options: options);
          } else {
            await client.stopSession(session.session, options: options);
          }
        } catch (error) {
          errors.add('${session.session.name}: $error');
        }
      }
      await state.refresh(group);
      if (errors.isNotEmpty) await _showWorkspaceError(errors.join('\n'));
    } finally {
      _busy.remove(group);
      if (mounted) setState(() {});
    }
  }

  Future<void> _open(AppState state, ConnectionGroup group, String name) async {
    await state.refresh(group);
    if (!mounted || !_available(group)) return;
    final workspace = group.workspaces
        .where((item) => item.name == name)
        .firstOrNull;
    if (workspace != null) widget.onOpen(workspace);
  }

  bool _available(ConnectionGroup group) =>
      group.connected && !_busy.contains(group);

  Future<void> _manage(
    AppState state,
    ConnectionGroup group, {
    DaemonWorkspace? workspace,
    bool delete = false,
    bool duplicate = false,
  }) async {
    if (!_busy.add(group)) return;
    setState(() {});
    try {
      if (!duplicate &&
          workspace != null &&
          state.activatedWorkspaceIds.contains(workspace.id)) {
        throw StateError('Close the workspace window before changing it.');
      }
      final client = group.connection!.client;
      final options = CallOptions(timeout: const Duration(seconds: 10));
      if (delete) {
        final confirmed = await showMacosAlertDialog<bool>(
          context: context,
          builder: (context) => MacosAlertDialog(
            appIcon: const MacosIcon(CupertinoIcons.trash, size: 40),
            title: Text('Delete ${workspace!.name}?'),
            message: const Text(
              'This will stop all its terminal sessions and remove their saved profiles.',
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
        if (confirmed != true || !mounted) return;
        await client.deleteWorkspace(
          rpc.WorkspaceRef(name: workspace!.name),
          options: options,
        );
      } else {
        final result = await showNameDialog(
          context,
          title: duplicate
              ? 'Duplicate workspace'
              : workspace == null
              ? 'New workspace'
              : 'Rename workspace',
          label: 'Workspace name',
          initialValue: duplicate ? '${workspace!.name} copy' : workspace?.name,
          trim: true,
        );
        if (result == null || result.isEmpty || !mounted) return;
        if (workspace == null) {
          await client.createWorkspace(
            rpc.WorkspaceRef(name: result),
            options: options,
          );
        } else if (duplicate) {
          await duplicateWorkspace(group, workspace, result, options);
        } else {
          await client.renameWorkspace(
            rpc.RenameWorkspaceRequest(name: workspace.name, newName: result),
            options: options,
          );
          if (state.dockLayout(workspace.id) case final layout?) {
            state.saveDockLayout(
              DaemonWorkspace(workspace.connection, result, []).id,
              layout,
            );
            if (workspace.name != result)
              state.saveDockLayout(workspace.id, null);
          }
        }
      }
      await state.refresh(group);
    } catch (error) {
      await _showWorkspaceError('$error');
    } finally {
      _busy.remove(group);
      if (mounted) setState(() {});
    }
  }

  Future<void> _showWorkspaceError(
    String error, {
    String title = 'Workspace change failed',
  }) async {
    if (mounted) {
      await showMacosAlertDialog<void>(
        context: context,
        builder: (context) => MacosAlertDialog(
          appIcon: const MacosIcon(
            CupertinoIcons.exclamationmark_triangle,
            size: 40,
          ),
          title: Text(title),
          message: SelectableText(error),
          primaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ),
      );
    }
  }

  Future<void> _toggleConnection(AppState state, ConnectionGroup group) async {
    final enable = !group.enabled;
    try {
      await state.setConnectionEnabled(group, enable);
    } catch (error) {
      await _showWorkspaceError(
        '$error',
        title: enable ? 'Could not connect' : 'Could not disconnect',
      );
    }
  }

  Future<void> _deleteConnection(AppState state, ConnectionGroup group) async {
    final confirmed = await showMacosAlertDialog<bool>(
      context: context,
      builder: (context) => MacosAlertDialog(
        appIcon: const MacosIcon(CupertinoIcons.trash, size: 36),
        title: Text('Delete ${group.profile.label}?'),
        message: const Text(
          'This removes the saved connection from the launcher. Its workspaces and sessions stay on the server.',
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
    if (!mounted || confirmed != true) return;
    try {
      await state.removeConnection(group);
    } catch (error) {
      if (!mounted) return;
      await showMacosAlertDialog<void>(
        context: context,
        builder: (context) => MacosAlertDialog(
          appIcon: const MacosIcon(
            CupertinoIcons.exclamationmark_triangle,
            size: 36,
          ),
          title: const Text('Could not delete connection'),
          message: SelectableText('$error'),
          primaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ),
      );
    }
  }

  Future<void> _connectionAction(
    BuildContext context,
    AppState state,
    ConnectionGroup group,
  ) async {
    switch (group.daemonIssue) {
      case DaemonIssue.missing:
      case DaemonIssue.versionMismatch:
      case DaemonIssue.sshFailed:
        await _add(context, state, group: group);
      case DaemonIssue.runningVersionMismatch:
      case DaemonIssue.unresponsive when group.profile.remote:
        final force = group.daemonIssue == DaemonIssue.unresponsive;
        if (!await confirmDaemonRestart(context, group, force: force) ||
            !context.mounted)
          return;
        try {
          await state.restartDaemon(group, (_) {}, force: force);
        } catch (error) {
          if (!context.mounted) return;
          await showMacosAlertDialog<void>(
            context: context,
            builder: (context) => MacosAlertDialog(
              appIcon: const MacosIcon(
                CupertinoIcons.exclamationmark_triangle,
                size: 36,
              ),
              title: const Text('Daemon recovery failed'),
              message: SelectableText('$error'),
              primaryButton: PushButton(
                controlSize: ControlSize.large,
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          );
        }
      default:
        await state.refresh(group);
    }
  }

  Future<void> _add(
    BuildContext context,
    AppState state, {
    ConnectionGroup? group,
  }) => showConnectionEditor(
    context,
    state,
    group: group,
    onSaved: widget.onConnectionSaved,
  );
}

enum _WorkspaceFilter {
  all('All statuses'),
  running('Running'),
  idle('Has idle');

  const _WorkspaceFilter(this.label);
  final String label;
}
