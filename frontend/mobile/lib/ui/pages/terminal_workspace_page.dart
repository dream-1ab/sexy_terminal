import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:grpc/grpc.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;
import 'package:sexy_terminal/daemon/workspace_actions.dart';
import 'package:sexy_terminal/state/app_state.dart';

import 'terminal_workspace_page/tabs/file_browser_tab.dart';
import 'terminal_workspace_page/tabs/resource_monitor_tab.dart';
import 'terminal_workspace_page/tabs/terminal_tab.dart';
import 'terminal_workspace_page/workspace_tab.dart';

String mobileWorkspaceLayoutKey(DaemonWorkspace workspace) =>
    'mobile:${workspace.id}';

class TerminalWorkspacePage extends StatefulWidget {
  const TerminalWorkspacePage({
    super.key,
    required this.workspace,
    this.initialSessionId,
  });
  final DaemonWorkspace workspace;
  final String? initialSessionId;

  @override
  State<TerminalWorkspacePage> createState() => _TerminalWorkspacePageState();
}

class _TerminalWorkspacePageState extends State<TerminalWorkspacePage> {
  static final _options = CallOptions(timeout: const Duration(seconds: 8));
  static const _monitor = ResourceMonitorTab.tabId;
  static const _files = FileBrowserTab.tabId;
  final _opened = <String>{};
  final _tools = <String>{};
  final _versions = <String, int>{};
  String? _selected;
  String? _error;
  bool _busy = false;

  DaemonWorkspace get _workspace => widget.workspace;
  AppState get _state => context.read<AppState>();

  @override
  void initState() {
    super.initState();
    final layout = _state.dockLayout(mobileWorkspaceLayoutKey(_workspace));
    if (layout?['tools'] case final List tools) {
      _tools.addAll(
        tools.whereType<String>().where((id) => id == _monitor || id == _files),
      );
    }
    _selected = switch (widget.initialSessionId) {
      final id? => TerminalTab.idFor(id),
      null =>
        layout?['selected'] is String ? layout!['selected'] as String : null,
    };
  }

  void _selectTab(String id) {
    setState(() => _selected = id);
    _state.saveDockLayout(mobileWorkspaceLayoutKey(_workspace), {
      'tools': _tools.toList(),
      'selected': id,
    });
  }

  Future<void> _change(Future<void> Function() action) async {
    if (_busy) return;
    final state = _state;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      await state.refreshConnection(_workspace.connection);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newTerminal(List<rpc.SessionInfo> sessions) => _change(
    () async {
      final added = await createUnnamedTerminal(_workspace, sessions, _options);
      if (mounted) _selectTab(TerminalTab.idFor(added.id));
    },
  );

  void _addTool(String id) {
    _tools.add(id);
    _selectTab(id);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final group = state.connections
        .where((entry) => identical(entry.connection, _workspace.connection))
        .firstOrNull;
    final sessions =
        group?.listing?.sessions
            .where((session) => session.session.workspace == _workspace.name)
            .toList() ??
        _workspace.sessions;
    final connection = _workspace.connection;
    final tabs = {
      for (final tab in <WorkspaceTab>[
        for (final session in sessions)
          TerminalTab(
            connection: connection,
            session: session,
            version: _versions[TerminalTab.idFor(session.id)] ?? 0,
            onRunningChanged: (_) =>
                unawaited(_state.refreshConnection(connection)),
            options: _options,
            onChange: (action) => _change(() async {
              await action();
              if (mounted) {
                setState(
                  () => _versions.update(
                    TerminalTab.idFor(session.id),
                    (value) => value + 1,
                    ifAbsent: () => 1,
                  ),
                );
              }
            }),
          ),
        if (_tools.contains(_monitor)) ResourceMonitorTab(connection),
        if (_tools.contains(_files)) FileBrowserTab(connection),
      ])
        tab.id: tab,
    };
    final selected = tabs.containsKey(_selected)
        ? _selected
        : tabs.keys.firstOrNull;
    _opened.retainAll(tabs.keys);
    if (selected != null) _opened.add(selected);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _workspace.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_workspace.connection.profile.label} · ${group?.statusLabel ?? 'Disconnected'}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Open tabs',
            onPressed: tabs.isEmpty ? null : () => _showTabs(tabs, selected),
            icon: Badge(
              label: Text('${tabs.length}'),
              child: const Icon(CupertinoIcons.rectangle_stack),
            ),
          ),
          ...?tabs[selected]?.buildActions(context),
          PopupMenuButton<String>(
            tooltip: 'New tab',
            icon: const Icon(CupertinoIcons.plus),
            enabled: !_busy,
            onSelected: (value) {
              if (value == 'session') {
                unawaited(_newTerminal(sessions));
              } else {
                _addTool(value);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'session', child: Text('New terminal')),
              PopupMenuItem(value: _monitor, child: Text('Resource Monitor')),
              PopupMenuItem(value: _files, child: Text('File Manager')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (tabs.isNotEmpty)
              ColoredBox(
                color: const Color(0xff202228),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      for (final entry in tabs.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: selected == entry.key
                                  ? const Color(0xff121416)
                                  : null,
                            ),
                            onPressed: () => _selectTab(entry.key),
                            icon: Icon(entry.value.icon, size: 14),
                            label: Text(entry.value.title),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.all(8),
                child: SelectableText(error),
              ),
            Expanded(
              child: selected == null
                  ? Center(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : () => _newTerminal(sessions),
                        icon: const Icon(CupertinoIcons.plus),
                        label: const Text('New terminal'),
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final id in tabs.keys)
                          if (_opened.contains(id))
                            Offstage(
                              key: ValueKey(id),
                              offstage: id != selected,
                              child: TickerMode(
                                enabled: id == selected,
                                child: ExcludeFocus(
                                  excluding: id != selected,
                                  child: MacosTheme(
                                    data: MacosThemeData.dark(),
                                    child: tabs[id]!.buildPane(context),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTabs(
    Map<String, WorkspaceTab> tabs,
    String? selected,
  ) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (context) => GridView.count(
        shrinkWrap: true,
        crossAxisCount: 2,
        childAspectRatio: 1.7,
        padding: const EdgeInsets.all(12),
        children: [
          for (final entry in tabs.entries)
            Card(
              color: entry.key == selected
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              child: InkWell(
                onTap: () => Navigator.pop(context, entry.key),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(entry.value.icon),
                    Text(
                      entry.value.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (mounted && result != null) _selectTab(result);
  }
}
