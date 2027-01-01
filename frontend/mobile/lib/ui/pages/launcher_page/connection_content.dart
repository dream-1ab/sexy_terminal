import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:provider/provider.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;
import 'package:sexy_terminal/daemon/workspace_actions.dart';
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/ui/pages/launcher_page/connection_status_dot.dart';

import '../terminal_workspace_page.dart';
import 'connection_overview.dart';
import 'launcher_widgets.dart';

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

class ConnectionContent extends StatefulWidget {
  const ConnectionContent({
    super.key,
    required this.connections,
    required this.selected,
    required this.onSelect,
    required this.onEdit,
    required this.onOpenWorkspace,
  });

  final List<ConnectionGroup> connections;
  final ConnectionGroup? selected;
  final ValueChanged<ConnectionGroup> onSelect;
  final ValueChanged<ConnectionGroup?> onEdit;
  final void Function(DaemonWorkspace, {String? sessionId}) onOpenWorkspace;

  @override
  State<ConnectionContent> createState() => _ConnectionContentState();
}

class _ConnectionContentState extends State<ConnectionContent>
    with AutomaticKeepAliveClientMixin<ConnectionContent> {
  String _query = '';
  bool _searchWorkspaces = false;
  final _workspaceChanges = <String>{};

  @override
  bool get wantKeepAlive => true;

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
                title: LauncherHeading(workspace.name),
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
          if (mounted) widget.onOpenWorkspace(current, sessionId: added.id);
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
              !await confirmLauncherAction(
                context,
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
          if (!await confirmLauncherAction(
                context,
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
            const LauncherHeading('Workspaces'),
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
      onTap: group.connected && !busy
          ? () => widget.onOpenWorkspace(workspace)
          : null,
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
          onTap: (index) => widget.onSelect(connections[index]),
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
    super.build(context);
    final state = context.watch<AppState>();
    final group = widget.selected;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.connections.isNotEmpty)
          _connectionTabs(widget.connections, group),
        const SizedBox(height: 12),
        if (group == null) ...[
          const LauncherHeading('Workspaces'),
          const SizedBox(height: 12),
          const Text('Connect to an SSH host to open its workspaces.'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => widget.onEdit(null),
            icon: const Icon(CupertinoIcons.plus),
            label: const Text('Add SSH connection'),
          ),
        ] else ...[
          if (group.loading) const LinearProgressIndicator(),
          if (group.error case final error?) ...[
            SelectableText(error),
            TextButton(
              onPressed: () => widget.onEdit(group),
              child: const Text('Edit connection'),
            ),
          ],
          if (group.connection case final connection? when group.connected) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: mobileHostIcon(group, size: 36),
              title: Text(group.profile.label),
              subtitle: Text(
                [
                  if (group.lastDaemonStatus case final status?)
                    '${status.operatingSystem} ${status.architecture}'.trim(),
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
    );
  }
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
