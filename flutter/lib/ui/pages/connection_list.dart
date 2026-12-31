import 'package:material_ui/material_ui.dart' show Icons, SelectableText;

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../window_navigator.dart';
import '../../daemon/workspace_actions.dart';
import '../../daemon/connection.dart';
import '../../daemon/ssh_setup.dart';
import '../components/app_context_menu.dart';
import '../components/connection_status_dot.dart';
import '../components/host_os_icon.dart';
import '../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../components/form_text_field.dart';
import '../components/sectioned_dialog.dart';
import 'connection_details.dart';
import 'mobile_access_dialog.dart';
import 'file_browser_pane.dart';
import 'resource_monitor_pane.dart';
import '../components/launcher_system_overview.dart';
import '../components/launcher_controls.dart';
import '../components/name_dialog.dart';

import 'package:grpc/grpc.dart' show CallOptions;

class ConnectionList extends StatefulWidget {
  const ConnectionList({
    super.key,
    required this.onOpen,
    required this.onSettings,
    required this.showOverview,
    required this.compactRows,
  });
  final ValueChanged<DaemonWorkspace> onOpen;
  final VoidCallback onSettings;
  final bool showOverview;
  final bool compactRows;

  @override
  State<ConnectionList> createState() => _ConnectionListState();
}

class _ConnectionListState extends State<ConnectionList> {
  final _busy = <ConnectionGroup>{};

  final _search = TextEditingController();
  String? _connectionLabel;
  var _filter = _WorkspaceFilter.all;
  var _collapsed = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = MacosTheme.of(context);
    final group =
        state.connections
            .where((item) => item.profile.label == _connectionLabel)
            .firstOrNull ??
        state.connections.firstOrNull;
    final headerHeight = WindowHeaderInset.of(context);
    final sidebarWidth = _collapsed ? 48.0 : 196.0;
    final sidebarToggle = MacosIconButton(
      semanticLabel: _collapsed ? 'Expand sidebar' : 'Collapse sidebar',
      backgroundColor: const Color(0x00000000),
      icon: const MacosIcon(
        CupertinoIcons.sidebar_left,
        size: 14,
        color: Color(0xffbdbdbd),
      ),
      onPressed: () => setState(() => _collapsed = !_collapsed),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Row(
          children: [
            SizedBox(
              width: sidebarWidth,
              child: ColoredBox(
                color: launcherSidebar,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (headerHeight > 0)
                        SizedBox(
                          height: (headerHeight - 8).clamp(0, double.infinity),
                        )
                      else
                        Align(
                          alignment: Alignment.centerRight,
                          child: sidebarToggle,
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 8, 0, 16),
                        child: Row(
                          children: [
                            Image.asset(
                              'assets/app_icon_reference.png',
                              width: 24,
                              height: 24,
                            ),
                            if (!_collapsed) ...[
                              const SizedBox(width: 7),
                              const Expanded(
                                child: Text(
                                  'Sexy Terminal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xffef4395),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!_collapsed)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 0, 0, 6),
                          child: Text(
                            'CONNECTIONS',
                            style: theme.typography.caption2.copyWith(
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final item in state.connections)
                              LauncherNavigationRow(
                                label: item.profile.label,
                                icon: item.profile.remote
                                    ? CupertinoIcons.cube
                                    : CupertinoIcons.device_laptop,
                                leading: switch (item
                                    .lastDaemonStatus
                                    ?.operatingSystem) {
                                  final os? when os.trim().isNotEmpty =>
                                    SizedBox(
                                      width: 14,
                                      child: Center(
                                        child: HostOsIcon(
                                          os,
                                          size: 14,
                                          color: item == group
                                              ? const Color(0xffffffff)
                                              : launcherLink,
                                        ),
                                      ),
                                    ),
                                  _ => null,
                                },
                                selected: item == group,
                                compact: _collapsed,
                                statusIndicator: ConnectionStatusDot(
                                  status: item.status,
                                ),
                                onPressed: () => setState(() {
                                  _connectionLabel = item.profile.label;
                                  _search.clear();
                                  _filter = _WorkspaceFilter.all;
                                }),
                              ),
                            if (_collapsed)
                              LauncherNavigationRow(
                                label: 'Add connection',
                                compact: true,
                                icon: CupertinoIcons.plus,
                                onPressed: () => _add(context, state),
                              )
                            else
                              Align(
                                alignment: Alignment.centerLeft,
                                child: LauncherLink(
                                  'Add connection',
                                  icon: CupertinoIcons.plus,
                                  onPressed: () => _add(context, state),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const ColoredBox(
                        color: launcherBorder,
                        child: SizedBox(height: 1),
                      ),
                      const SizedBox(height: 6),
                      LauncherNavigationRow(
                        label: 'Settings',
                        compact: _collapsed,
                        icon: CupertinoIcons.slider_horizontal_3,
                        onPressed: widget.onSettings,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: group == null
                  ? const Center(
                      child: Text('Add a connection to view workspaces.'),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: headerHeight),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1120),
                              child: _connectionContent(context, state, group),
                            ),
                          ),
                        ),
                        ColoredBox(
                          color: launcherPanel,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                ConnectionStatusDot(status: group.status),
                                const SizedBox(width: 7),
                                ConnectionStatusColor(
                                  status: group.status,
                                  builder: (color) => Text(
                                    group.connected
                                        ? 'Daemon running'
                                        : group.statusLabel,
                                    style: theme.typography.caption2.copyWith(
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
        if (headerHeight > 0)
          Positioned(
            left: _collapsed ? (Platform.isMacOS ? 80 : 9) : sidebarWidth - 40,
            top: 0,
            height: headerHeight,
            child: Center(child: sidebarToggle),
          ),
      ],
    );
  }

  Widget _connectionContent(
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
        if (!await _confirmRestart(context, group, force: force) ||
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

  Future<bool> _confirmRestart(
    BuildContext context,
    ConnectionGroup group, {
    bool force = false,
  }) async =>
      await showMacosAlertDialog<bool>(
        context: context,
        builder: (context) => MacosAlertDialog(
          appIcon: const MacosIcon(CupertinoIcons.arrow_clockwise, size: 36),
          title: Text('Restart daemon on ${group.profile.label}?'),
          message: Text(
            force
                ? 'Recovery terminates the verified daemon process and starts it again with the same config. Active terminal sessions can be lost.'
                : 'Restarting stops all active terminal sessions on this server.',
          ),
          secondaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          primaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restart'),
          ),
        ),
      ) ??
      false;

  Future<bool> _confirmUninstall(
    BuildContext context,
    ConnectionGroup group,
  ) async =>
      await showMacosAlertDialog<bool>(
        context: context,
        builder: (context) => MacosAlertDialog(
          appIcon: const MacosIcon(CupertinoIcons.trash, size: 36),
          title: Text('Uninstall daemon on ${group.profile.label}?'),
          message: const Text(
            'This removes login startup and stops all active terminal '
            'sessions on this host. Workspace files and daemon binaries are kept.',
          ),
          secondaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          primaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Uninstall'),
          ),
        ),
      ) ??
      false;

  ({String host, int? port})? _sshTarget(
    TextEditingController host,
    TextEditingController username,
    TextEditingController port,
  ) {
    final name = host.text.trim();
    final user = username.text.trim();
    final number = int.tryParse(port.text.trim());
    final invalid = RegExp(r'[@\s]');
    if (name.isEmpty ||
        name.startsWith('-') ||
        invalid.hasMatch(name) ||
        invalid.hasMatch(user) ||
        (port.text.trim().isNotEmpty &&
            (number == null || number < 1 || number > 65535))) {
      return null;
    }
    return (host: user.isEmpty ? name : '$user@$name', port: number);
  }

  Future<void> _add(
    BuildContext context,
    AppState state, {
    ConnectionGroup? group,
  }) async {
    final existing = group?.profile;
    final label = TextEditingController(text: existing?.label);
    final path = TextEditingController(text: existing?.executable);
    final host = TextEditingController(text: existing?.host);
    final username = TextEditingController(text: existing?.username);
    final port = TextEditingController(text: existing?.port?.toString());
    final forwards = [
      for (final rule in existing?.forwards ?? <SshForward>[])
        _ForwardFields(rule),
    ];
    final removedForwards = <_ForwardFields>[];
    try {
      var remote = existing?.remote ?? false;
      var compressSsh = existing?.compressSsh ?? true;
      String? error;
      String? progress;
      // Read status when the Daemon tab is first shown.
      Future<rpc.DaemonLifecycleStatus>? daemonStatus;
      Future<rpc.DaemonLifecycleStatus> readStatus(ConnectionGroup target) =>
          target.connection!.client.getDaemonLifecycleStatus(
            rpc.Empty(),
            options: CallOptions(timeout: const Duration(seconds: 20)),
          );

      Future<void> changeInstallation(
        BuildContext context,
        StateSetter setState,
        ConnectionGroup target, {
        required bool uninstall,
      }) async {
        if (uninstall && !await _confirmUninstall(context, target)) return;
        if (!context.mounted || !target.connected || progress != null) return;
        setState(() {
          progress = uninstall ? 'Uninstalling daemon…' : 'Installing daemon…';
          error = null;
        });
        try {
          final status = uninstall
              ? await state.uninstallDaemon(target)
              : await target.connection!.client.installDaemon(
                  rpc.DaemonInstallRequest(),
                  options: CallOptions(timeout: const Duration(seconds: 30)),
                );
          if (context.mounted) {
            setState(() {
              daemonStatus = Future.value(status);
            });
          }
        } catch (failure) {
          if (context.mounted) setState(() => error = '$failure');
        } finally {
          if (context.mounted) setState(() => progress = null);
        }
      }

      await showSectionedDialog<void>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => SectionedDialog(
            title: group == null ? 'Add connection' : 'Edit connection',
            canClose: progress == null,
            sections: [
              DialogSection('Connection', [
                MacosPopupButton<bool>(
                  value: remote,
                  items: const [
                    MacosPopupMenuItem(value: false, child: Text('Localhost')),
                    MacosPopupMenuItem(value: true, child: Text('SSH')),
                  ],
                  onChanged: progress == null
                      ? (value) => setState(() => remote = value ?? false)
                      : null,
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _ConnectionField(
                        label: 'Connection name',
                        controller: label,
                        enabled: progress == null,
                      ),
                    ),
                    if (remote) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ConnectionField(
                          label: 'Username',
                          controller: username,
                          enabled: progress == null,
                        ),
                      ),
                    ],
                  ],
                ),
                if (remote) ...[
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _ConnectionField(
                          label: 'Host',
                          controller: host,
                          enabled: progress == null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 90,
                        child: _ConnectionField(
                          label: 'Port',
                          controller: port,
                          enabled: progress == null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      MacosCheckbox(
                        value: compressSsh,
                        onChanged: progress == null
                            ? (value) => setState(() => compressSsh = value)
                            : null,
                      ),
                      const SizedBox(width: 7),
                      const Text('SSH compression'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Windows remote hosts are experimental. Daemon startup and '
                    'connectivity may be unreliable.',
                    style: MacosTheme.of(context).typography.caption1,
                  ),
                ],
              ]),
              if (remote)
                DialogSection('Authentication', [
                  const Text('SSH public key'),
                  const SizedBox(height: 6),
                  Text(
                    'Set up SSH public-key authentication before connecting. '
                    'Password authentication is unsupported. If your key has '
                    'a passphrase, load it into ssh-agent first.',
                    style: MacosTheme.of(context).typography.caption1,
                  ),
                ]),
              if (remote)
                DialogSection('Port forwarding', [
                  Text(
                    'Local -L listens on this Mac and connects to the SSH host. Remote -R listens on the SSH host and connects back to this Mac. SOCKS5 -D listens on this Mac and proxies TCP connections through SSH.',
                    style: MacosTheme.of(context).typography.caption1,
                  ),
                  const SizedBox(height: 6),
                  for (final (index, rule) in forwards.indexed)
                    Padding(
                      key: ObjectKey(rule),
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _ForwardEditor(
                        rule: rule,
                        enabled: progress == null,
                        onDirectionChanged: (value) => setState(() {
                          forwards[index].mode = value;
                        }),
                        onRemove: () => setState(
                          () => removedForwards.add(forwards.removeAt(index)),
                        ),
                      ),
                    ),
                  PushButton(
                    controlSize: ControlSize.small,
                    onPressed: progress == null
                        ? () => setState(() => forwards.add(_ForwardFields()))
                        : null,
                    child: const Text('Add forward'),
                  ),
                ]),
              DialogSection('Daemon', [
                if (group != null)
                  ListenableBuilder(
                    listenable: state,
                    builder: (context, _) {
                      final version =
                          group.daemonVersionLabel ??
                          'Daemon version unavailable';
                      return Text(
                        '${group.statusLabel} · $version',
                        style: MacosTheme.of(context).typography.caption1,
                      );
                    },
                  ),
                if (group != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PushButton(
                      controlSize: ControlSize.small,
                      onPressed: progress == null
                          ? () => showConnectionDetails(context, group)
                          : null,
                      child: const Text('Connection details'),
                    ),
                  ),
                FormTextField(
                  controller: path,
                  placeholder: 'Daemon executable path (optional)',
                  enabled: progress == null,
                ),
                if (group != null && group.enabled)
                  PushButton(
                    controlSize: ControlSize.regular,
                    onPressed: progress != null
                        ? null
                        : () async {
                            final starting = group.daemonStopped;
                            if ((!starting &&
                                    !await _confirmRestart(context, group)) ||
                                !context.mounted) {
                              return;
                            }
                            setState(() {
                              progress = starting
                                  ? 'Starting daemon…'
                                  : 'Restarting daemon…';
                              error = null;
                            });
                            try {
                              if (starting) {
                                await state.startDaemon(group);
                              } else {
                                await state.restartDaemon(group, (message) {
                                  if (context.mounted) {
                                    setState(() => progress = message);
                                  }
                                });
                              }
                              if (context.mounted) {
                                setState(() {
                                  progress = null;
                                  error = group.error;
                                  daemonStatus = null;
                                });
                              }
                            } catch (failure) {
                              if (context.mounted)
                                setState(() {
                                  progress = null;
                                  error = '$failure';
                                });
                            }
                          },
                    child: Text(
                      group.daemonStopped ? 'Start daemon' : 'Restart daemon',
                    ),
                  ),
                if (group != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: ListenableBuilder(
                      listenable: state,
                      builder: (_, _) {
                        final canManage = group.connected && progress == null;
                        if (canManage) daemonStatus ??= readStatus(group);
                        return FutureBuilder<rpc.DaemonLifecycleStatus>(
                          future: daemonStatus,
                          builder: (statusContext, snapshot) {
                            final status = snapshot.data;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Installation on ${group.profile.label}',
                                  style: MacosTheme.of(statusContext)
                                      .typography
                                      .headline,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    PushButton(
                                      controlSize: ControlSize.regular,
                                      onPressed: canManage
                                          ? () => changeInstallation(
                                              context,
                                              setState,
                                              group,
                                              uninstall: false,
                                            )
                                          : null,
                                      child: Text(
                                        status?.startupRegistered == true
                                            ? 'Reinstall daemon'
                                            : 'Install daemon',
                                      ),
                                    ),
                                    PushButton(
                                      controlSize: ControlSize.regular,
                                      secondary: true,
                                      onPressed: canManage
                                          ? () => changeInstallation(
                                              context,
                                              setState,
                                              group,
                                              uninstall: true,
                                            )
                                          : null,
                                      child: const Text('Uninstall daemon…'),
                                    ),
                                    PushButton(
                                      controlSize: ControlSize.regular,
                                      secondary: true,
                                      onPressed: canManage
                                          ? () {
                                              final pending = readStatus(group);
                                              setState(() {
                                                daemonStatus = pending;
                                              });
                                            }
                                          : null,
                                      child: const Text('Refresh status'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting)
                                  const Text('Checking daemon status…')
                                else if (snapshot.hasError)
                                  Text(
                                    'Could not read status: ${snapshot.error}',
                                  )
                                else if (status != null) ...[
                                  if (!group.connected && !group.daemonStopped)
                                    const Text('Last reported status'),
                                  _DaemonInstallationStatus(status: status),
                                ] else
                                  const Text(
                                    'Connect to the daemon to manage its installation.',
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
              ]),
            ],
            status: switch ((progress, error)) {
              (final message?, _) => Text(message),
              (_, final message?) => SelectableText(message),
              _ => null,
            },
            leadingAction: remote
                ? PushButton(
                    controlSize: ControlSize.regular,
                    secondary: true,
                    onPressed: progress != null
                        ? null
                        : () async {
                            final target = _sshTarget(host, username, port);
                            if (target == null) {
                              setState(
                                () => error = 'Enter valid SSH settings.',
                              );
                              return;
                            }
                            setState(() {
                              progress = 'Testing SSH authentication…';
                              error = null;
                            });
                            try {
                              await SshSetup(
                                target.host,
                                target.port,
                                compress: compressSsh,
                              ).testAuthentication();
                              if (context.mounted) {
                                setState(
                                  () => error = 'SSH authentication succeeded.',
                                );
                              }
                            } catch (failure) {
                              if (context.mounted)
                                setState(() => error = '$failure');
                            } finally {
                              if (context.mounted)
                                setState(() => progress = null);
                            }
                          },
                    child: const Text('Test connection'),
                  )
                : null,
            actions: [
              PushButton(
                controlSize: ControlSize.regular,
                secondary: true,
                onPressed: progress != null
                    ? null
                    : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: progress != null
                    ? null
                    : () async {
                        final target = _sshTarget(host, username, port);
                        if (label.text.trim().isEmpty ||
                            state.connections.any(
                              (item) =>
                                  item != group &&
                                  item.profile.label == label.text.trim(),
                            ) ||
                            (remote && target == null)) {
                          setState(
                            () => error =
                                'Enter a unique label and valid SSH settings.',
                          );
                          return;
                        }
                        final rules = <SshForward>[];
                        try {
                          if (remote) {
                            final listeners = <(bool, int)>{};
                            for (final fields in forwards) {
                              final rule = fields.toRule();
                              if (!listeners.add((
                                rule.remote,
                                rule.listenPort,
                              ))) {
                                throw const FormatException(
                                  'Each listen port must be unique within its forwarding direction.',
                                );
                              }
                              rules.add(rule);
                            }
                          }
                        } on FormatException catch (failure) {
                          setState(() => error = failure.message);
                          return;
                        }
                        final profile = ConnectionProfile(
                          label.text.trim(),
                          path.text.trim().isEmpty
                              ? 'sexy_terminald'
                              : path.text.trim(),
                          host: remote ? host.text.trim() : '',
                          username: remote ? username.text.trim() : '',
                          port: remote ? target?.port : null,
                          compressSsh: compressSsh,
                          forwards: rules,
                        );
                        setState(() {
                          progress = 'Connecting…';
                          error = null;
                        });
                        try {
                          await state.addConnection(
                            profile,
                            replacing: group,
                            confirmUpload: (installed) async {
                              if (!context.mounted) return false;
                              return await showMacosAlertDialog<bool>(
                                    context: context,
                                    builder: (dialogContext) => MacosAlertDialog(
                                      appIcon: const MacosIcon(
                                        CupertinoIcons.arrow_up_circle,
                                        size: 36,
                                      ),
                                      title: const Text(
                                        'Upload terminal daemon?',
                                      ),
                                      message: Text(
                                        installed == null
                                            ? 'Upload the matching daemon build to ${profile.sshTarget} and start it? If a daemon is running, it will be restarted and its active terminals will stop.'
                                            : 'The remote executable reports $installed. Upload a compatible build and restart the daemon? Restarting stops active terminals.',
                                      ),
                                      secondaryButton: PushButton(
                                        controlSize: ControlSize.large,
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Cancel'),
                                      ),
                                      primaryButton: PushButton(
                                        controlSize: ControlSize.large,
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: const Text(
                                          'Upload and activate',
                                        ),
                                      ),
                                    ),
                                  ) ??
                                  false;
                            },
                            onProgress: (message) {
                              if (context.mounted)
                                setState(() => progress = message);
                            },
                          );
                          if (mounted) {
                            this.setState(
                              () => _connectionLabel = profile.label,
                            );
                          }
                          if (context.mounted) Navigator.pop(context);
                        } catch (failure) {
                          if (context.mounted)
                            setState(() {
                              progress = null;
                              error = '$failure';
                            });
                        }
                      },
                child: Text(group == null ? 'Connect' : 'Save changes'),
              ),
            ],
          ),
        ),
      );
    } finally {
      for (final rule in [...forwards, ...removedForwards]) {
        rule.dispose();
      }
      for (final controller in [label, path, host, username, port]) {
        controller.dispose();
      }
    }
  }
}

class _ConnectionField extends StatelessWidget {
  const _ConnectionField({
    required this.label,
    required this.controller,
    required this.enabled,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label),
      const SizedBox(height: 4),
      FormTextField(controller: controller, enabled: enabled),
    ],
  );
}

enum _WorkspaceFilter {
  all('All statuses'),
  running('Running'),
  idle('Has idle');

  const _WorkspaceFilter(this.label);
  final String label;
}

class _ForwardEditor extends StatelessWidget {
  const _ForwardEditor({
    required this.rule,
    required this.enabled,
    required this.onDirectionChanged,
    required this.onRemove,
  });
  final _ForwardFields rule;
  final bool enabled;
  final ValueChanged<String> onDirectionChanged;
  final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: MacosTheme.of(context).canvasColor,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(
            child: FormTextField(
              controller: rule.leftHost,
              placeholder: rule.remote ? 'Remote host' : 'Local host',
              enabled: enabled,
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 58,
            child: FormTextField(
              controller: rule.leftPort,
              placeholder: 'Port',
              enabled: enabled,
            ),
          ),
          MacosPopupButton<String>(
            value: rule.mode,
            items: const [
              MacosPopupMenuItem(value: 'local', child: Text('Local -L →')),
              MacosPopupMenuItem(value: 'remote', child: Text('Remote -R ←')),
              MacosPopupMenuItem(value: 'dynamic', child: Text('SOCKS5 -D')),
            ],
            onChanged: enabled
                ? (value) => onDirectionChanged(value ?? rule.mode)
                : null,
          ),
          if (rule.mode != 'dynamic') ...[
            Expanded(
              child: FormTextField(
                controller: rule.rightHost,
                placeholder: rule.remote ? 'Local host' : 'Remote host',
                enabled: enabled,
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 58,
              child: FormTextField(
                controller: rule.rightPort,
                placeholder: 'Port',
                enabled: enabled,
              ),
            ),
          ],
          MacosIconButton(
            icon: const MacosIcon(CupertinoIcons.xmark_circle, size: 16),
            onPressed: enabled ? onRemove : null,
          ),
        ],
      ),
    ),
  );
}

class _ForwardFields {
  _ForwardFields([SshForward? rule])
    : mode = rule?.dynamicProxy == true
          ? 'dynamic'
          : rule?.remote == true
          ? 'remote'
          : 'local',
      leftHost = TextEditingController(text: '127.0.0.1'),
      leftPort = TextEditingController(text: rule?.listenPort.toString()),
      rightHost = TextEditingController(text: rule?.host ?? '127.0.0.1'),
      rightPort = TextEditingController(text: rule?.port.toString());

  String mode;
  bool get remote => mode == 'remote';
  final TextEditingController leftHost, leftPort, rightHost, rightPort;

  SshForward toRule() {
    final listenPort = int.tryParse(leftPort.text.trim());
    if (mode == 'dynamic') {
      if (listenPort == null || listenPort < 1 || listenPort > 65535) {
        throw const FormatException(
          'Enter a SOCKS5 listen port from 1 to 65535.',
        );
      }
      return SshForward.dynamic(listenPort);
    }
    final destinationPort = int.tryParse(rightPort.text.trim());
    var destination = rightHost.text.trim();
    if (destination.startsWith('[') && destination.endsWith(']')) {
      destination = destination.substring(1, destination.length - 1);
    }
    if (listenPort == null ||
        listenPort < 1 ||
        listenPort > 65535 ||
        destinationPort == null ||
        destinationPort < 1 ||
        destinationPort > 65535 ||
        !RegExp(r'^[a-zA-Z0-9_.:%-]+$').hasMatch(destination)) {
      throw const FormatException(
        'Each forward needs ports from 1 to 65535 and a destination hostname or IP address.',
      );
    }
    return SshForward(remote, listenPort, destination, destinationPort);
  }

  void dispose() {
    leftHost.dispose();
    leftPort.dispose();
    rightHost.dispose();
    rightPort.dispose();
  }
}

class _DaemonInstallationStatus extends StatelessWidget {
  const _DaemonInstallationStatus({required this.status});

  final rpc.DaemonLifecycleStatus status;

  @override
  Widget build(BuildContext context) {
    final fields = [
      (
        'Installed version',
        status.installed ? status.installedVersion : 'None',
      ),
      ('Running version', status.running ? status.runningVersion : 'Stopped'),
      ('Login startup', status.startupRegistered ? 'Enabled' : 'Disabled'),
      ('Startup mechanism', status.startupMechanism),
      if (status.installed)
        ('Installed executable', status.installedExecutable),
      if (status.running) ('Running executable', status.runningExecutable),
      ('Workspace config', status.workspaceConfig),
      ('Log file', status.logPath),
      ('Host OS', status.hostOperatingSystem),
      ('Architecture', status.hostArchitecture),
    ];
    return Column(
      children: [
        for (final (label, value) in fields)
          if (value.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 130, child: Text(label)),
                  Expanded(child: Text(value)),
                ],
              ),
            ),
      ],
    );
  }
}
