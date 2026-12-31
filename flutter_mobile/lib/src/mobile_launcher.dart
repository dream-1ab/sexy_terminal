import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:provider/provider.dart';
import 'package:sexy_terminal/app_state.dart';
import 'package:sexy_terminal/ui/components/connection_status_dot.dart';
import 'package:sexy_terminal/ui/components/host_os_icon.dart';
import 'package:sexy_terminal/terminal_appearance.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/daemon_binaries.dart';
import 'package:sexy_terminal/daemon/hardware_details.dart';
import 'package:sexy_terminal/daemon/workspace_actions.dart';
import 'package:sexy_terminal/daemon/generated/monitoring.pbgrpc.dart';
import 'package:sexy_terminal/daemon/ssh_setup.dart' show DaemonIssue;
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;

import 'ssh_credentials.dart';
import 'connection_import.dart';
import 'package:sexy_terminal_core/connection_export.dart';
import 'package:sexy_terminal_core/transporter.dart';
import 'mobile_workspace.dart';

enum _WorkspaceAction {
  newTerminal('New terminal'),
  rename('Rename workspace'),
  duplicate('Duplicate workspace'),
  startAll('Start all sessions'),
  stopAll('Stop all sessions'),
  delete('Delete workspace');

  const _WorkspaceAction(this.label);
  final String label;
}

enum _ConnectionAction { details, toggle, reconnect, edit, daemon, delete }

class MobileLauncher extends StatefulWidget {
  const MobileLauncher({super.key});

  @override
  State<MobileLauncher> createState() => _MobileLauncherState();
}

class _MobileLauncherState extends State<MobileLauncher> {
  static const _workspacesPage = 1;
  final _pages = PageController(initialPage: _workspacesPage);
  int _page = _workspacesPage;

  void _goToPage(int index) {
    if (!_pages.hasClients) return;
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  String? _selected;
  String _query = '';
  bool _searchWorkspaces = false;
  final _workspaceChanges = <String>{};
  final _manualChecks = Expando<DateTime>();

  Future<void> _edit(ConnectionGroup? group) async {
    ExportedConnection? imported;
    if (group == null) {
      final setup = await showModalBottomSheet<ConnectionSetup>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (option, icon, label) in const [
                (
                  ConnectionSetup.direct,
                  CupertinoIcons.slider_horizontal_3,
                  'Direct configuration',
                ),
                (
                  ConnectionSetup.scan,
                  CupertinoIcons.qrcode_viewfinder,
                  'Scan QR code',
                ),
                (
                  ConnectionSetup.file,
                  CupertinoIcons.folder,
                  'Import encrypted file',
                ),
              ])
                ListTile(
                  leading: Icon(icon),
                  title: Text(label),
                  onTap: () => Navigator.pop(context, option),
                ),
            ],
          ),
        ),
      );
      if (!mounted || setup == null) return;
      if (setup != ConnectionSetup.direct) {
        imported = await importConnection(context, setup);
        if (!mounted || imported == null) return;
      }
    }
    final selected = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => _ConnectionEditor(group: group, imported: imported),
      ),
    );
    if (mounted && selected != null) setState(() => _selected = selected);
  }

  Future<void> _connectionAction(
    AppState state,
    ConnectionGroup group,
    _ConnectionAction action,
  ) async {
    try {
      switch (action) {
        case _ConnectionAction.details:
          await _connectionDetails(group);
        case _ConnectionAction.toggle:
          await state.setConnectionEnabled(group, !group.enabled);
        case _ConnectionAction.reconnect:
          _manualChecks[group] = DateTime.now();
          await state.refresh(group);
        case _ConnectionAction.edit:
          await _edit(group);
        case _ConnectionAction.daemon:
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => _DaemonManager(state: state, group: group),
          );
        case _ConnectionAction.delete:
          if (!await _confirmAction(
                'Delete connection?',
                'Remove ${group.profile.label} from this phone?',
                'Delete connection',
                destructive: true,
              ) ||
              !mounted)
            return;
          final key = credentialKey(group.profile);
          await state.removeConnection(group);
          if (mounted && _selected == group.profile.label) {
            setState(() => _selected = null);
          }
          if (!state.connections.any(
            (item) => credentialKey(item.profile) == key,
          )) {
            await credentials.delete(key: key);
          }
      }
    } catch (error) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Connection action failed'),
          content: SingleChildScrollView(child: SelectableText('$error')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _showDisconnected(AppState state, ConnectionGroup group) async {
    final error = group.error?.trim();
    final retry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${group.profile.label} is disconnected'),
        content: SingleChildScrollView(
          child: SelectableText(
            error == null || error.isEmpty ? 'Connection unavailable.' : error,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (!group.daemonStopped)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reconnect now'),
            ),
        ],
      ),
    );
    if (mounted && retry == true) {
      await _connectionAction(state, group, _ConnectionAction.reconnect);
    }
  }

  static const _detailsDividerColor = Color(0x14ffffff);

  Future<void> _connectionDetails(ConnectionGroup group) {
    final profile = group.profile;
    final daemon = group.lastDaemonStatus;
    final lifecycle = group.connected ? _readDaemonLifecycle(group) : null;
    final hardware = group.connected
        ? group.connection?.monitor.getHardwareInfo(
            HardwareInfoRequest(),
            options: CallOptions(timeout: const Duration(seconds: 8)),
          )
        : null;
    final checked = _manualChecks[group];
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.96,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: Text(
                  'Connection details',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
              const Divider(height: 1, color: _detailsDividerColor),
              Expanded(
                child: FutureBuilder<HardwareInfo>(
                  future: hardware,
                  builder: (context, snapshot) => SelectionArea(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _detailsSection(context, 'Connection', [
                          ('Name', profile.label),
                          ('Status', group.statusLabel),
                          (
                            'Endpoint',
                            profile.remote
                                ? '${profile.sshTarget}:${profile.port ?? 22}'
                                : 'Localhost',
                          ),
                          (
                            'Last manual check',
                            checked == null
                                ? 'Not checked'
                                : MaterialLocalizations.of(
                                        context,
                                      ).formatShortDate(checked) +
                                      ' · ' +
                                      MaterialLocalizations.of(
                                        context,
                                      ).formatTimeOfDay(
                                        TimeOfDay.fromDateTime(checked),
                                      ),
                          ),
                          ('Last error', group.error),
                          (
                            'Port forwarding',
                            group.profile.forwards.isEmpty
                                ? null
                                : group.connection?.forwardingStatus.value.name,
                          ),
                          (
                            'Forwarding error',
                            group.connection?.forwardingError,
                          ),
                        ]),
                        _detailsSection(context, 'Daemon', [
                          (
                            group.connected
                                ? 'Running version'
                                : 'Last reported version',
                            daemon?.version,
                          ),
                          ('Expected version', daemonVersion),
                          ('Configured command', profile.executable),
                          ('Running executable', daemon?.executable),
                          ('Configuration file', daemon?.profiles),
                          ('Working directory', daemon?.workingDirectory),
                        ]),
                        if (lifecycle != null)
                          FutureBuilder<rpc.DaemonLifecycleStatus>(
                            future: lifecycle,
                            builder: (context, snapshot) => _detailsSection(
                              context,
                              'Daemon installation',
                              [
                                if (snapshot.data case final status?)
                                  ..._daemonLifecycleFields(status)
                                else
                                  (
                                    'Status',
                                    snapshot.hasError
                                        ? 'Unavailable'
                                        : 'Loading…',
                                  ),
                              ],
                            ),
                          ),
                        _detailsSection(context, 'Target system', [
                          ('Operating system', daemon?.operatingSystem),
                          ('Architecture', daemon?.architecture),
                          ('Hostname', daemon?.hostname),
                          ('Kernel', daemon?.kernelVersion),
                          if (snapshot.data case final info?)
                            ...hardwareFields(info)
                          else
                            (
                              'Hardware inventory',
                              hardware == null
                                  ? 'Available when connected'
                                  : snapshot.hasError
                                  ? '${snapshot.error}'
                                  : 'Loading…',
                            ),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailsSection(
    BuildContext context,
    String title,
    List<(String, String?)> fields,
  ) {
    final theme = Theme.of(context);
    final rows = fields.where((field) => field.$2?.isNotEmpty == true);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _detailsDividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            for (final (index, (label, value)) in rows.indexed) ...[
              if (index > 0)
                const Divider(height: 1, color: _detailsDividerColor),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 9,
                      child: Text(
                        label,
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(flex: 11, child: Text(value!)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmAction(
    String title,
    String message,
    String action, {
    bool destructive = false,
    bool enabled = true,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: enabled ? () => Navigator.pop(context, true) : null,
              style: destructive
                  ? TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    )
                  : null,
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  void _openWorkspace(DaemonWorkspace workspace, {String? sessionId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MobileWorkspace(workspace: workspace, initialSessionId: sessionId),
      ),
    );
  }

  Future<void> _workspaceMenu(
    AppState state,
    ConnectionGroup group,
    DaemonWorkspace workspace,
  ) async {
    final running = workspace.sessions
        .where((session) => session.running)
        .length;
    final action = await showModalBottomSheet<_WorkspaceAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            children: [
              ListTile(
                title: _Heading(workspace.name),
                trailing: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
              const Divider(height: 1, color: Color(0x14ffffff)),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 4,
                ),
                child: Text(
                  '${group.profile.label} · $running/${workspace.sessions.length} running',
                ),
              ),
              for (final item in _WorkspaceAction.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size.fromHeight(44),
                      backgroundColor: item == _WorkspaceAction.delete
                          ? const Color(0xff3b272a)
                          : const Color(0xff2a2c34),
                      foregroundColor: item == _WorkspaceAction.delete
                          ? colors.error
                          : colors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: switch (item) {
                      _WorkspaceAction.startAll
                          when running == workspace.sessions.length =>
                        null,
                      _WorkspaceAction.stopAll when running == 0 => null,
                      _ => () => Navigator.pop(context, item),
                    },
                    child: Text(item.label),
                  ),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted ||
        action == null ||
        !group.connected ||
        !identical(group.connection, workspace.connection) ||
        _workspaceChanges.contains(workspace.id))
      return;
    final client = workspace.connection.client;
    final options = CallOptions(timeout: const Duration(seconds: 10));
    final current = group.workspaces
        .where((item) => item.name == workspace.name)
        .firstOrNull;
    if (current == null) return;
    setState(() => _workspaceChanges.add(workspace.id));
    var refreshNeeded = false;
    try {
      switch (action) {
        case _WorkspaceAction.newTerminal:
          refreshNeeded = true;
          final added = await createUnnamedTerminal(
            current,
            current.sessions,
            options,
          );
          await state.refresh(group);
          refreshNeeded = false;
          if (mounted) _openWorkspace(current, sessionId: added.id);
        case _WorkspaceAction.rename:
        case _WorkspaceAction.duplicate:
          final duplicate = action == _WorkspaceAction.duplicate;
          final name = await showDialog<String>(
            context: context,
            builder: (_) => _WorkspaceName(
              title: action.label,
              submitLabel: duplicate ? 'Duplicate' : 'Rename',
              initialName: duplicate
                  ? '${workspace.name} copy'
                  : workspace.name,
            ),
          );
          if (!mounted || name == null) return;
          if (duplicate) {
            refreshNeeded = true;
            await duplicateWorkspace(group, current, name, options);
          } else if (name != workspace.name) {
            refreshNeeded = true;
            await client.renameWorkspace(
              rpc.RenameWorkspaceRequest(name: workspace.name, newName: name),
              options: options,
            );
            final oldKey = mobileWorkspaceLayoutKey(workspace);
            if (state.dockLayout(oldKey) case final layout?) {
              final renamed = DaemonWorkspace(workspace.connection, name, []);
              state.saveDockLayout(mobileWorkspaceLayoutKey(renamed), layout);
              state.saveDockLayout(oldKey, null);
            }
          }
        case _WorkspaceAction.startAll:
        case _WorkspaceAction.stopAll:
          final start = action == _WorkspaceAction.startAll;
          if (!start &&
              !await _confirmAction(
                'Stop all sessions?',
                'Stop the running terminal sessions in ${workspace.name}?',
                'Stop all sessions',
              ))
            return;
          if (!mounted) return;
          refreshNeeded = true;
          final failures = <String>[];
          final sessions =
              group.workspaces
                  .where((item) => item.name == workspace.name)
                  .firstOrNull
                  ?.sessions ??
              current.sessions;
          for (final session in sessions.where(
            (item) => item.running != start,
          )) {
            try {
              if (start) {
                await client.restartSession(session.session, options: options);
              } else {
                await client.stopSession(session.session, options: options);
              }
            } catch (error) {
              failures.add('${session.session.name}: $error');
            }
          }
          if (failures.isNotEmpty) throw StateError(failures.join('\n'));
        case _WorkspaceAction.delete:
          if (!await _confirmAction(
                'Delete ${workspace.name}?',
                'This stops its terminal sessions and removes their saved profiles.',
                'Delete workspace',
                destructive: true,
              ) ||
              !mounted)
            return;
          refreshNeeded = true;
          await client.deleteWorkspace(
            rpc.WorkspaceRef(name: workspace.name),
            options: options,
          );
          state.saveDockLayout(mobileWorkspaceLayoutKey(workspace), null);
      }
    } catch (error) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Workspace action failed'),
            content: SingleChildScrollView(child: SelectableText('$error')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } finally {
      try {
        if (refreshNeeded) await state.refresh(group);
      } finally {
        if (mounted) setState(() => _workspaceChanges.remove(workspace.id));
      }
    }
  }

  Widget _workspaceList(AppState state, ConnectionGroup group) {
    final workspaces = group.workspaces.toList();
    final visible = workspaces
        .where((workspace) => workspace.name.toLowerCase().contains(_query))
        .toList();
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const _Heading('Workspaces'),
            const SizedBox(width: 8),
            Chip(
              label: Text('${workspaces.length}'),
              side: BorderSide.none,
              backgroundColor: colors.surface,
              visualDensity: VisualDensity.compact,
            ),
            const Spacer(),
            IconButton(
              tooltip: _searchWorkspaces
                  ? 'Close workspace search'
                  : 'Search workspaces',
              icon: Icon(
                _searchWorkspaces ? Icons.close : CupertinoIcons.search,
              ),
              onPressed: () => setState(() {
                _searchWorkspaces = !_searchWorkspaces;
                if (!_searchWorkspaces) _query = '';
              }),
            ),
            IconButton.filled(
              tooltip: 'New workspace',
              onPressed: group.connected ? () => _createWorkspace(group) : null,
              icon: const Icon(CupertinoIcons.plus),
            ),
          ],
        ),
        if (_searchWorkspaces)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Search workspaces'),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
          ),
        if (visible.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                for (final (index, workspace) in visible.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, color: Color(0x14ffffff)),
                  _workspaceTile(state, group, workspace),
                ],
              ],
            ),
          ),
        ] else if (_query.isNotEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No matching workspaces'),
          ),
      ],
    );
  }

  Widget _workspaceTile(
    AppState state,
    ConnectionGroup group,
    DaemonWorkspace workspace,
  ) {
    final total = workspace.sessions.length;
    final segments = total.clamp(0, 8);
    final running = workspace.sessions.where((item) => item.running).length;
    final colors = Theme.of(context).colorScheme;
    final busy = _workspaceChanges.contains(workspace.id);
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(CupertinoIcons.cube_box, color: colors.primary),
      ),
      title: Text(
        workspace.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Row(
        children: [
          if (total > 0)
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var index = 0; index < segments; index++)
                    Flexible(
                      child: Container(
                        margin: const EdgeInsets.only(right: 3),
                        width: 8,
                        height: 4,
                        decoration: BoxDecoration(
                          color: index * total < running * segments
                              ? const Color(0xff50d6b3)
                              : colors.onSurfaceVariant.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Text('$running/$total running'),
        ],
      ),
      onTap: group.connected && !busy ? () => _openWorkspace(workspace) : null,
      trailing: busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : IconButton(
              tooltip: 'Workspace actions',
              color: colors.primary,
              onPressed: group.connected
                  ? () => _workspaceMenu(state, group, workspace)
                  : null,
              icon: const Icon(CupertinoIcons.ellipsis),
            ),
    );
  }

  Future<void> _createWorkspace(ConnectionGroup group) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _WorkspaceName(),
    );
    if (!mounted || name == null) return;
    final state = context.read<AppState>();
    try {
      await group.connection!.client.createWorkspace(
        rpc.WorkspaceRef(name: name),
        options: CallOptions(timeout: const Duration(seconds: 8)),
      );
      await state.refresh(group);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void _openTool(DaemonConnection connection, {required bool monitor}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MobileConnectionTool(connection: connection, monitor: monitor),
      ),
    );
  }

  Widget _connectionTabs(
    List<ConnectionGroup> connections,
    ConnectionGroup? selected,
  ) {
    final index = connections.indexOf(selected ?? connections.first);
    return LayoutBuilder(
      builder: (context, constraints) => DefaultTabController(
        key: ValueKey((connections.length, index)),
        length: connections.length,
        initialIndex: index,
        child: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: const Color(0x14ffffff),
          labelPadding: EdgeInsets.zero,
          onTap: (index) =>
              setState(() => _selected = connections[index].profile.label),
          tabs: [
            for (final item in connections)
              Tab(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth:
                        constraints.maxWidth /
                        (connections.length > 3 ? 3 : connections.length),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ConnectionStatusDot(status: item.status, size: 8),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 134),
                          child: Text(
                            item.profile.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group =
        state.connections
            .where((item) => item.profile.label == _selected)
            .firstOrNull ??
        state.connections.firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Image.asset(
                'assets/app_icon_reference.png',
                package: 'sexy_terminal',
                width: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Sexy terminal',
              style: TextStyle(
                color: Color(0xffff4fa7),
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _page,
        onDestinationSelected: _goToPage,
        destinations: const [
          NavigationDestination(
            icon: Icon(CupertinoIcons.link),
            label: 'Connections',
          ),
          NavigationDestination(
            icon: Icon(CupertinoIcons.square_grid_2x2),
            label: 'Workspaces',
          ),
          NavigationDestination(
            icon: Icon(CupertinoIcons.gear),
            label: 'Settings',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PageView(
          controller: _pages,
          onPageChanged: (index) => setState(() => _page = index),
          children: [
            for (var index = 0; index < 3; index++)
              ListView(
                key: PageStorageKey(index),
                padding: const EdgeInsets.all(16),
                children: switch (index) {
                  0 => [
                    const _Heading('Connections'),
                    for (final item in state.connections)
                      Card(
                        child: ListTile(
                          leading: _mobileHostIcon(item, size: 28),
                          title: Text(item.profile.label),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ExcludeSemantics(
                                    child: ConnectionStatusDot(
                                      status: item.status,
                                      size: 8,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: ConnectionStatusColor(
                                      status: item.status,
                                      builder: (color) => Text.rich(
                                        TextSpan(
                                          text: '${item.profile.sshTarget} · ',
                                          children: [
                                            TextSpan(
                                              text: item.statusLabel,
                                              style: TextStyle(color: color),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (item.enabled &&
                                  !item.loading &&
                                  !item.connected &&
                                  !item.daemonStopped)
                                Text(
                                  item.error?.trim().isNotEmpty == true
                                      ? item.error!
                                      : 'Connection unavailable.',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                          onTap: () {
                            if (item.daemonStopped &&
                                item.enabled &&
                                !item.loading) {
                              unawaited(
                                _connectionAction(
                                  state,
                                  item,
                                  _ConnectionAction.daemon,
                                ),
                              );
                              return;
                            }
                            if (item.enabled &&
                                !item.loading &&
                                !item.connected) {
                              unawaited(_showDisconnected(state, item));
                              return;
                            }
                            setState(() => _selected = item.profile.label);
                            _goToPage(_workspacesPage);
                          },
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: item.enabled
                                    ? 'Disconnect'
                                    : 'Connect',
                                icon: Icon(
                                  item.enabled
                                      ? Icons.link_off
                                      : CupertinoIcons.link,
                                ),
                                onPressed: item.loading
                                    ? null
                                    : () => unawaited(
                                        _connectionAction(
                                          state,
                                          item,
                                          _ConnectionAction.toggle,
                                        ),
                                      ),
                              ),
                              PopupMenuButton<_ConnectionAction>(
                                onSelected: (action) => unawaited(
                                  _connectionAction(state, item, action),
                                ),
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: _ConnectionAction.details,
                                    child: Text('Connection details'),
                                  ),
                                  PopupMenuItem(
                                    value: _ConnectionAction.reconnect,
                                    enabled:
                                        item.enabled &&
                                        !item.loading &&
                                        !item.daemonStopped,
                                    child: const Text('Reconnect now'),
                                  ),
                                  const PopupMenuItem(
                                    value: _ConnectionAction.edit,
                                    child: Text('Edit SSH connection'),
                                  ),
                                  PopupMenuItem(
                                    value: _ConnectionAction.daemon,
                                    enabled: item.enabled && !item.loading,
                                    child: const Text('Manage daemon'),
                                  ),
                                  PopupMenuItem(
                                    value: _ConnectionAction.delete,
                                    enabled: !item.loading,
                                    child: Text(
                                      'Delete connection',
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _edit(null),
                      icon: const Icon(CupertinoIcons.plus),
                      label: const Text('Add SSH connection'),
                    ),
                  ],
                  1 => [
                    if (state.connections.isNotEmpty)
                      _connectionTabs(state.connections, group),
                    const SizedBox(height: 12),
                    if (group == null) ...[
                      const _Heading('Workspaces'),
                      const SizedBox(height: 12),
                      const Text(
                        'Connect to an SSH host to open its workspaces.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _edit(null),
                        icon: const Icon(CupertinoIcons.plus),
                        label: const Text('Add SSH connection'),
                      ),
                    ] else ...[
                      if (group.loading) const LinearProgressIndicator(),
                      if (group.error case final error?) ...[
                        SelectableText(error),
                        TextButton(
                          onPressed: () => _edit(group),
                          child: const Text('Edit connection'),
                        ),
                      ],
                      if (group.connection case final connection?
                          when group.connected) ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: _mobileHostIcon(group, size: 36),
                          title: Text(group.profile.label),
                          subtitle: Text(
                            [
                              if (group.lastDaemonStatus case final status?)
                                '${status.operatingSystem} ${status.architecture}'
                                    .trim(),
                              ?group.daemonVersionLabel,
                            ].where((value) => value.isNotEmpty).join(' · '),
                          ),
                        ),
                        MobileOverview(
                          monitoring: connection.monitoring,
                          onMonitor: () => _openTool(connection, monitor: true),
                          onFiles: () => _openTool(connection, monitor: false),
                        ),
                      ],
                      _workspaceList(state, group),
                    ],
                  ],
                  _ => [const _Heading('Settings'), const _MobileAppearance()],
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _MobileAppearance extends StatefulWidget {
  const _MobileAppearance();

  @override
  State<_MobileAppearance> createState() => _MobileAppearanceState();
}

class _MobileAppearanceState extends State<_MobileAppearance> {
  String _themeQuery = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final appearance = state.globalAppearance;
    final matching = state.themePresets.where(
      (preset) => preset.name.toLowerCase().contains(_themeQuery),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: appearance.theme.background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '❯ pwd\n~/Projects\n❯ │',
            style: TextStyle(
              fontFamily: appearance.fontFamily,
              fontSize: appearance.mobileFontSize,
              color: appearance.theme.foreground,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search color themes',
            prefixIcon: Icon(CupertinoIcons.search),
          ),
          onChanged: (value) =>
              setState(() => _themeQuery = value.trim().toLowerCase()),
        ),
        RadioGroup<String>(
          groupValue: state.globalThemeId,
          onChanged: (id) {
            if (id != null) unawaited(state.selectGlobalTheme(id));
          },
          child: Column(
            children: [
              for (final preset in matching.take(12))
                RadioListTile<String>(
                  value: preset.id,
                  title: Text(preset.name),
                ),
              if (matching.isEmpty) const Text('No matching themes'),
            ],
          ),
        ),
        ListTile(
          title: const Text('Terminal font size'),
          subtitle: Text('${appearance.mobileFontSize.round()} px'),
        ),
        Slider(
          value: appearance.mobileFontSize,
          min: TerminalAppearanceProfile.mobileMinFontSize,
          max: TerminalAppearanceProfile.mobileMaxFontSize,
          divisions: 8,
          label: '${appearance.mobileFontSize.round()} px',
          onChanged: (value) => unawaited(
            state.updateGlobalAppearance(appearance.copyWith(fontSize: value)),
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
  );
}

class _WorkspaceName extends StatefulWidget {
  const _WorkspaceName({
    this.title = 'New workspace',
    this.submitLabel = 'Create',
    this.initialName = '',
  });

  final String title, submitLabel, initialName;
  @override
  State<_WorkspaceName> createState() => _WorkspaceNameState();
}

class _WorkspaceNameState extends State<_WorkspaceName> {
  late String _name = widget.initialName;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextFormField(
      initialValue: widget.initialName,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Workspace name'),
      onChanged: (value) => setState(() => _name = value.trim()),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _name.isEmpty ? null : () => Navigator.pop(context, _name),
        child: Text(widget.submitLabel),
      ),
    ],
  );
}

class _DaemonManager extends StatefulWidget {
  const _DaemonManager({required this.state, required this.group});

  final AppState state;
  final ConnectionGroup group;

  @override
  State<_DaemonManager> createState() => _DaemonManagerState();
}

class _DaemonManagerState extends State<_DaemonManager> {
  late final _command = TextEditingController(
    text: widget.group.profile.executable,
  );
  String? _message;
  bool _busy = false;
  late Future<rpc.DaemonLifecycleStatus>? _lifecycle = widget.group.connected
      ? _readDaemonLifecycle(widget.group)
      : null;

  Future<void> _changeInstallation({required bool uninstall}) async {
    final group = widget.group;
    if (uninstall) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Uninstall daemon on ${group.profile.label}?'),
          content: const Text(
            'This disables login startup and stops active terminal sessions. '
            'Workspace files and daemon binaries are kept.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Uninstall'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    if (_busy || !group.connected) return;
    await _run(() async {
      final status = uninstall
          ? await widget.state.uninstallDaemon(group)
          : await group.connection!.client.installDaemon(
              rpc.DaemonInstallRequest(),
              options: CallOptions(timeout: const Duration(seconds: 30)),
            );
      if (mounted) {
        setState(() {
          _lifecycle = Future.value(status);
        });
      }
    });
  }

  void _refreshLifecycle() {
    final pending = widget.group.connected
        ? _readDaemonLifecycle(widget.group)
        : null;
    setState(() {
      _lifecycle = pending;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _message = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _command.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final daemon = group.lastDaemonStatus;
    final dirty = _command.text.trim() != group.profile.executable;
    final canControl = !_busy && !dirty && !group.loading && group.enabled;
    const divider = Divider(height: 1, color: Color(0x14ffffff));
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  'Manage daemon',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                trailing: IconButton(
                  tooltip: 'Close',
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
              divider,
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: _mobileHostIcon(group, size: 32),
                      title: Text(group.profile.label),
                      subtitle: Text(
                        [
                          group.statusLabel,
                          ?group.daemonVersionLabel,
                        ].join(' · '),
                      ),
                    ),
                    if (daemon != null && daemon.executable.isNotEmpty)
                      SelectableText(
                        '${group.connected ? 'Active binary' : 'Last reported binary'}: ${daemon.executable}',
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _command,
                      enabled: !_busy,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Configured binary or command',
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (dirty)
                      const Text(
                        'Save the command before starting or restarting.',
                      ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(
                              () => _command.text = 'sexy_terminald',
                            ),
                      child: const Text('Use default command'),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (group.daemonStopped)
                          FilledButton.tonal(
                            onPressed: canControl
                                ? () => _run(() async {
                                    await widget.state.startDaemon(group);
                                    if (mounted) _refreshLifecycle();
                                    if (group.error case final error?)
                                      throw StateError(error);
                                  })
                                : null,
                            child: const Text('Start'),
                          )
                        else ...[
                          FilledButton.tonal(
                            onPressed: canControl
                                ? () => _run(() async {
                                    await widget.state.restartDaemon(
                                      group,
                                      (message) {
                                        if (mounted)
                                          setState(() => _message = message);
                                      },
                                      force:
                                          group.daemonIssue ==
                                          DaemonIssue.unresponsive,
                                    );
                                    if (mounted) _refreshLifecycle();
                                    if (group.error case final error?)
                                      throw StateError(error);
                                    if (mounted)
                                      setState(() => _message = null);
                                  })
                                : null,
                            child: Text(
                              group.daemonIssue == DaemonIssue.unresponsive
                                  ? 'Force restart'
                                  : 'Restart',
                            ),
                          ),
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.error,
                            ),
                            onPressed: canControl && group.connected
                                ? () => _run(() async {
                                    await widget.state.stopDaemon(group);
                                    if (mounted) _refreshLifecycle();
                                  })
                                : null,
                            child: const Text('Stop'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Daemon installation',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    FutureBuilder<rpc.DaemonLifecycleStatus>(
                      future: _lifecycle,
                      builder: (context, snapshot) {
                        final status = snapshot.data;
                        final canManage = canControl && group.connected;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                FilledButton.tonal(
                                  onPressed: canManage
                                      ? () => _changeInstallation(
                                          uninstall: false,
                                        )
                                      : null,
                                  child: Text(
                                    status?.startupRegistered == true
                                        ? 'Reinstall daemon'
                                        : 'Install daemon',
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: canManage
                                      ? () =>
                                            _changeInstallation(uninstall: true)
                                      : null,
                                  child: const Text('Uninstall daemon…'),
                                ),
                                TextButton(
                                  onPressed: canManage
                                      ? _refreshLifecycle
                                      : null,
                                  child: const Text('Refresh status'),
                                ),
                              ],
                            ),
                            if (snapshot.connectionState ==
                                ConnectionState.waiting)
                              const Text('Checking daemon status…')
                            else if (snapshot.hasError)
                              SelectableText(
                                'Could not read status: ${snapshot.error}',
                              )
                            else if (status != null) ...[
                              for (final (label, value)
                                  in _daemonLifecycleFields(status))
                                if (value.isNotEmpty)
                                  SelectableText('$label: $value'),
                            ] else
                              const Text(
                                'Connect to the daemon to view its installation.',
                              ),
                          ],
                        );
                      },
                    ),
                    if (_busy) const LinearProgressIndicator(),
                    if (_message case final message?) SelectableText(message),
                  ],
                ),
              ),
              divider,
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed:
                            !_busy && dirty && _command.text.trim().isNotEmpty
                            ? () => _run(() async {
                                await widget.state.saveDaemonCommand(
                                  group,
                                  _command.text.trim(),
                                );
                                if (mounted)
                                  setState(() => _message = 'Command saved.');
                              })
                            : null,
                        child: const Text('Save command'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _mobileHostIcon(ConnectionGroup group, {required double size}) {
  final os = group.lastDaemonStatus?.operatingSystem;
  return os == null || os.trim().isEmpty
      ? Icon(CupertinoIcons.cube_box, size: size)
      : SizedBox(
          width: size,
          child: Center(child: HostOsIcon(os, size: size)),
        );
}

Future<rpc.DaemonLifecycleStatus> _readDaemonLifecycle(ConnectionGroup group) =>
    group.connection!.client.getDaemonLifecycleStatus(
      rpc.Empty(),
      options: CallOptions(timeout: const Duration(seconds: 20)),
    );

List<(String, String)> _daemonLifecycleFields(
  rpc.DaemonLifecycleStatus status,
) => [
  ('Installed version', status.installed ? status.installedVersion : 'None'),
  ('Running version', status.running ? status.runningVersion : 'Stopped'),
  ('Login startup', status.startupRegistered ? 'Enabled' : 'Disabled'),
  ('Startup mechanism', status.startupMechanism),
  if (status.installed) ('Installed executable', status.installedExecutable),
  if (status.running) ('Running executable', status.runningExecutable),
  ('Workspace config', status.workspaceConfig),
  ('Log file', status.logPath),
];

class _ConnectionEditor extends StatefulWidget {
  const _ConnectionEditor({this.group, this.imported});
  final ExportedConnection? imported;
  final ConnectionGroup? group;
  @override
  State<_ConnectionEditor> createState() => _ConnectionEditorState();
}

enum _ForwardMode {
  local('Local −L'),
  remote('Remote −R'),
  proxy('SOCKS5 −D');

  const _ForwardMode(this.label);
  final String label;
}

class _ForwardDraft {
  _ForwardDraft([SshForward? rule])
    : mode = rule?.dynamicProxy == true
          ? _ForwardMode.proxy
          : rule?.remote == true
          ? _ForwardMode.remote
          : _ForwardMode.local,
      listen = rule?.listenPort.toString() ?? '',
      host = rule?.host.isNotEmpty == true ? rule!.host : '127.0.0.1',
      port = rule == null || rule.dynamicProxy ? '' : rule.port.toString();

  _ForwardMode mode;
  String listen, host, port;

  SshForward toRule() {
    final listenPort = int.parse(listen.trim());
    if (mode == _ForwardMode.proxy) return SshForward.dynamic(listenPort);
    var destination = host.trim();
    if (destination.startsWith('[') && destination.endsWith(']')) {
      destination = destination.substring(1, destination.length - 1);
    }
    return SshForward(
      mode == _ForwardMode.remote,
      listenPort,
      destination,
      int.parse(port.trim()),
    );
  }
}

class _ConnectionEditorState extends State<_ConnectionEditor> {
  final _form = GlobalKey<FormState>();
  final _connectionSection = GlobalKey();
  final _authenticationSection = GlobalKey();
  final _forwardingSection = GlobalKey();

  void _showSection(GlobalKey section) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (section.currentContext case final target?) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 220),
      );
    }
  }

  late final _forwards = [
    for (final rule in widget.group?.profile.forwards ?? const <SshForward>[])
      _ForwardDraft(rule),
  ];

  late final _label = TextEditingController(
    text: widget.imported?.label ?? widget.group?.profile.label,
  );
  late final _host = TextEditingController(
    text: widget.imported?.host ?? widget.group?.profile.host,
  );
  late final _port = TextEditingController(
    text: '${widget.imported?.port ?? widget.group?.profile.port ?? 22}',
  );
  late final _user = TextEditingController(
    text: widget.imported?.username ?? widget.group?.profile.username,
  );
  late final _fingerprint = TextEditingController(
    text: widget.imported?.hostFingerprint,
  );
  final _key = TextEditingController();
  final _passphrase = TextEditingController();
  bool _busy = false;
  String? _status;

  Future<void> _save({bool testOnly = false}) async {
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      Scrollable.ensureVisible(
        invalid.first.context,
        duration: const Duration(milliseconds: 220),
      );
      return;
    }
    final forwards = _forwards.map((draft) => draft.toRule()).toList();
    if (forwards.map((rule) => (rule.remote, rule.listenPort)).toSet().length !=
        forwards.length) {
      setState(
        () => _status = 'Each listener must use a unique port on its host.',
      );
      return;
    }
    final profile = ConnectionProfile(
      _label.text.trim(),
      widget.group?.profile.executable ?? 'sexy_terminald',
      host: _host.text.trim(),
      port: int.parse(_port.text.trim()),
      username: _user.text.trim(),
      compressSsh: widget.group?.profile.compressSsh ?? true,
      forwards: forwards,
    );
    final privateKey = widget.imported?.privateKey ?? _key.text.trim();
    final keyId = credentialKey(profile);
    final state = context.read<AppState>();
    setState(() {
      _busy = true;
      _status = 'Connecting…';
    });
    try {
      final previous = await credentials.read(key: keyId);
      if (privateKey.isEmpty && previous == null) {
        throw StateError(
          'Enter the SSH private key and trusted server fingerprint.',
        );
      }
      if (privateKey.isNotEmpty) {
        if (!_fingerprint.text.trim().startsWith('SHA256:')) {
          throw StateError('Enter the trusted SHA256 host fingerprint.');
        }
        await credentials.write(
          key: keyId,
          value: jsonEncode({
            'key': privateKey,
            'fingerprint': _fingerprint.text.trim(),
            'passphrase': _passphrase.text.isEmpty ? null : _passphrase.text,
          }),
        );
      }
      if (testOnly) {
        try {
          await state.testSshConnection(profile);
          if (mounted) setState(() => _status = 'SSH connection succeeded.');
        } finally {
          if (previous == null) {
            await credentials.delete(key: keyId);
          } else {
            await credentials.write(key: keyId, value: previous);
          }
          if (mounted) setState(() => _busy = false);
        }
        return;
      }
      try {
        await state.addConnection(
          profile,
          replacing: widget.group,
          onProgress: (message) {
            if (mounted) setState(() => _status = message);
          },
        );
      } catch (_) {
        if (previous == null) {
          await credentials.delete(key: keyId);
        } else {
          await credentials.write(key: keyId, value: previous);
        }
        rethrow;
      }
      if (mounted) Navigator.pop(context, profile.label);
    } catch (error) {
      if (mounted)
        setState(() {
          _status = '$error';
          _busy = false;
        });
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _label,
      _host,
      _port,
      _user,
      _fingerprint,
      _key,
      _passphrase,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.group == null ? 'Add SSH connection' : 'Edit SSH connection',
        ),
        automaticallyImplyLeading: !_busy,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  for (final (label, section) in [
                    ('Connection', _connectionSection),
                    ('Authentication', _authenticationSection),
                    ('Port forwarding', _forwardingSection),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        side: BorderSide.none,
                        label: Text(label),
                        onPressed: () => _showSection(section),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _editorSection(_connectionSection, 'Connection', [
                        _field(_label, 'Connection name'),
                        _field(_user, 'Username'),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _field(_host, 'Host')),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 88,
                              child: _field(_port, 'Port', port: true),
                            ),
                          ],
                        ),
                      ]),
                      _editorSection(_authenticationSection, 'Authentication', [
                        _field(
                          _fingerprint,
                          'Trusted host fingerprint',
                          required: false,
                        ),
                        if (widget.imported == null) ...[
                          _field(
                            _key,
                            'SSH private key',
                            required: false,
                            lines: 4,
                          ),
                          _field(
                            _passphrase,
                            'Key passphrase',
                            required: false,
                            secret: true,
                          ),
                        ] else
                          const ListTile(
                            leading: Icon(CupertinoIcons.lock),
                            title: Text('Imported SSH key'),
                          ),
                      ]),
                      _editorSection(_forwardingSection, 'Port forwarding', [
                        const Text(
                          'Local −L listens on this phone. Remote −R listens on the SSH server. '
                          'SOCKS5 −D opens a proxy on this phone.',
                        ),
                        for (final draft in _forwards)
                          KeyedSubtree(
                            key: ObjectKey(draft),
                            child: _forwardEditor(draft),
                          ),
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          onPressed: _busy
                              ? null
                              : () {
                                  setState(
                                    () => _forwards.add(_ForwardDraft()),
                                  );
                                },
                          icon: const Icon(Icons.add),
                          label: const Text('Add forward'),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            if (_busy) const LinearProgressIndicator(),
            if (_status case final status?)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 90),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: SelectableText(status),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: _busy ? null : () => _save(testOnly: true),
                      child: const Text('Test connection'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : _save,
                      child: Text(
                        widget.group == null ? 'Connect' : 'Save changes',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _editorSection(GlobalKey key, String title, List<Widget> children) =>
      Padding(
        key: key,
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      );

  Widget _forwardEditor(_ForwardDraft draft) {
    final remote = draft.mode == _ForwardMode.remote;
    return Card(
      elevation: 0,
      color: const Color(0xff202228),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<_ForwardMode>(
                    initialValue: draft.mode,
                    decoration: const InputDecoration(labelText: 'Direction'),
                    items: [
                      for (final mode in _ForwardMode.values)
                        DropdownMenuItem(value: mode, child: Text(mode.label)),
                    ],
                    onChanged: _busy
                        ? null
                        : (mode) {
                            if (mode != null) setState(() => draft.mode = mode);
                          },
                  ),
                ),
                IconButton(
                  tooltip: 'Remove forward',
                  onPressed: _busy
                      ? null
                      : () => setState(() => _forwards.remove(draft)),
                  icon: const Icon(CupertinoIcons.xmark_circle),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: remote
                          ? 'Listen on SSH server'
                          : 'Listen on this phone',
                    ),
                    child: const Text('127.0.0.1'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 96,
                  child: _forwardField(
                    draft.listen,
                    'Listen port',
                    (value) => draft.listen = value,
                    port: true,
                  ),
                ),
              ],
            ),
            if (draft.mode != _ForwardMode.proxy)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _forwardField(
                      draft.host,
                      remote
                          ? 'Destination from phone'
                          : 'Destination from server',
                      (value) => draft.host = value,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 96,
                    child: _forwardField(
                      draft.port,
                      'Dest. port',
                      (value) => draft.port = value,
                      port: true,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _forwardField(
    String initialValue,
    String label,
    ValueChanged<String> onChanged, {
    bool port = false,
  }) => Padding(
    key: ValueKey(label),
    padding: const EdgeInsets.only(bottom: 8),
    child: TextFormField(
      initialValue: initialValue,
      enabled: !_busy,
      decoration: InputDecoration(labelText: label),
      keyboardType: port ? TextInputType.number : TextInputType.url,
      onChanged: onChanged,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (port) {
          final number = int.tryParse(text);
          return number == null || number < 1 || number > 65535
              ? 'Enter a port from 1 to 65535'
              : null;
        }
        return RegExp(
              r'^(?:[a-zA-Z0-9_.:%-]+|\[[a-fA-F0-9:.%_-]+\])$',
            ).hasMatch(text)
            ? null
            : 'Enter a hostname or IP address';
      },
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = true,
    bool port = false,
    bool secret = false,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      obscureText: secret,
      maxLines: lines,
      enableSuggestions: !secret && lines == 1,
      autocorrect: false,
      keyboardType: port ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return 'Required';
        final number = int.tryParse(text);
        if (port && (number == null || number < 1 || number > 65535))
          return 'Enter a port from 1 to 65535';
        return null;
      },
    ),
  );
}
