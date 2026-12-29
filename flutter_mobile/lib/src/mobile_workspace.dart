import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/app_state.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/connection_monitor.dart';
import 'package:sexy_terminal/daemon/workspace_actions.dart';
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;
import 'package:sexy_terminal/theme_presets.dart';
import 'package:sexy_terminal/ui/components/launcher_system_overview.dart';
import 'package:sexy_terminal/ui/pages/file_browser_pane.dart';
import 'package:sexy_terminal/ui/pages/resource_monitor_pane.dart';
import 'package:sexy_terminal/ui/pages/terminal_pane.dart';

class MobileOverview extends StatelessWidget {
  const MobileOverview({
    super.key,
    required this.monitoring,
    required this.onMonitor,
    required this.onFiles,
  });

  final ConnectionMonitor monitoring;
  final VoidCallback onMonitor, onFiles;

  static const _divider = Color(0x14ffffff);
  static const _blue = Color(0xff85b9ff);
  static const _purple = Color(0xffb79aff);

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        ListenableBuilder(
          listenable: monitoring,
          builder: (context, _) {
            final usage = overviewUsage(monitoring);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  _metric(context, 'CPU', Icons.memory, _blue, usage.cpu),
                  const SizedBox(
                    width: 1,
                    height: 88,
                    child: ColoredBox(color: _divider),
                  ),
                  _metric(
                    context,
                    'Memory',
                    Icons.view_week_outlined,
                    _purple,
                    usage.memory,
                  ),
                  const SizedBox(
                    width: 1,
                    height: 88,
                    child: ColoredBox(color: _divider),
                  ),
                  _metric(
                    context,
                    'GPU',
                    Icons.developer_board_outlined,
                    const Color(0xff50d6b3),
                    usage.gpu,
                  ),
                ],
              ),
            );
          },
        ),
        const Divider(height: 1, color: _divider),
        Row(
          children: [
            _tool(
              context,
              'Monitor',
              CupertinoIcons.waveform_path,
              _blue,
              onMonitor,
            ),
            _tool(
              context,
              'File Manager',
              CupertinoIcons.folder,
              _purple,
              onFiles,
            ),
          ],
        ),
      ],
    ),
  );

  Widget _metric(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    List<double?> values,
  ) {
    final value = values.lastOrNull;
    final theme = Theme.of(context);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              value == null ? '—' : '${value.round()}%',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 36,
              child: UsageSparkline(color: color, values: values),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tool(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    ),
  );
}

class MobileConnectionTool extends StatelessWidget {
  const MobileConnectionTool({
    super.key,
    required this.connection,
    required this.monitor,
  });

  final DaemonConnection connection;
  final bool monitor;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(monitor ? 'Resource Monitor' : 'File Manager')),
    body: SafeArea(
      top: false,
      child: MacosTheme(
        data: MacosThemeData.dark(),
        child: monitor
            ? ResourceMonitorPane(monitoring: connection.monitoring)
            : FileBrowserPane(client: connection.files),
      ),
    ),
  );
}

String mobileWorkspaceLayoutKey(DaemonWorkspace workspace) =>
    'mobile:${workspace.id}';

class MobileWorkspace extends StatefulWidget {
  const MobileWorkspace({
    super.key,
    required this.workspace,
    this.initialSessionId,
  });
  final DaemonWorkspace workspace;
  final String? initialSessionId;

  @override
  State<MobileWorkspace> createState() => _MobileWorkspaceState();
}

class _MobileWorkspaceState extends State<MobileWorkspace> {
  static final _options = CallOptions(timeout: const Duration(seconds: 8));
  static const _monitor = 'tool:monitor';
  static const _files = 'tool:files';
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
      final id? => 'session:$id',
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
      if (mounted) _selectTab('session:${added.id}');
    },
  );

  void _addTool(String id) {
    _tools.add(id);
    _selectTab(id);
  }

  TerminalThemePreset? _sessionTheme(rpc.SessionInfo session) {
    try {
      final json = session.metadata.json;
      if (json.isEmpty) return null;
      final preset =
          (jsonDecode(json) as Map<String, dynamic>)['terminalTheme'];
      if (preset is Map<String, dynamic>)
        return TerminalThemePreset.fromJson(preset);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
    return null;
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
    final tabs = {
      for (final session in sessions)
        'session:${session.id}': session.session.name,
      if (_tools.contains(_monitor)) _monitor: 'Monitor',
      if (_tools.contains(_files)) _files: 'Files',
    };
    final selected = tabs.containsKey(_selected)
        ? _selected
        : tabs.keys.firstOrNull;
    _opened.retainAll(tabs.keys);
    if (selected != null) _opened.add(selected);
    final session = sessions
        .where((entry) => 'session:${entry.id}' == selected)
        .firstOrNull;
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
          if (session != null)
            IconButton(
              tooltip: 'Terminal actions',
              onPressed: () => _actions(session),
              icon: const Icon(CupertinoIcons.ellipsis),
            ),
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
                            icon: Icon(_tabIcon(entry.key), size: 14),
                            label: Text(entry.value),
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
                                    child: _pane(id, sessions),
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

  IconData _tabIcon(String id) => switch (id) {
    _monitor => CupertinoIcons.waveform_path,
    _files => CupertinoIcons.folder,
    _ => Icons.terminal,
  };

  Widget _pane(String id, List<rpc.SessionInfo> sessions) {
    final connection = _workspace.connection;
    if (id == _monitor)
      return ResourceMonitorPane(monitoring: connection.monitoring);
    if (id == _files) return FileBrowserPane(client: connection.files);
    final session = sessions.firstWhere((item) => 'session:${item.id}' == id);
    return TerminalPane(
      key: ValueKey((id, _versions[id] ?? 0)),
      connection: connection,
      session: session.session,
      initiallyRunning: session.running,
      themePreset: _sessionTheme(session),
      mobile: true,
      onRunningChanged: (_) => unawaited(_state.refreshConnection(connection)),
      controls: (_, send, keyboard, copy) =>
          _TerminalKeys(send: send, showKeyboard: keyboard, copy: copy),
    );
  }

  Future<void> _showTabs(Map<String, String> tabs, String? selected) async {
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
                    Icon(_tabIcon(entry.key)),
                    Text(
                      entry.value,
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

  Future<void> _actions(rpc.SessionInfo session) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(session.session.name)),
            ListTile(
              leading: const Icon(CupertinoIcons.arrow_clockwise),
              title: Text(
                session.running ? 'Restart terminal' : 'Start terminal',
              ),
              onTap: () => Navigator.pop(context, 'restart'),
            ),
            if (session.running)
              ListTile(
                leading: const Icon(CupertinoIcons.stop),
                title: const Text('Stop terminal'),
                onTap: () => Navigator.pop(context, 'stop'),
              ),
            ListTile(
              leading: const Icon(CupertinoIcons.xmark),
              title: const Text('Close tab and delete session'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    await _change(() async {
      final client = _workspace.connection.client;
      switch (action) {
        case 'restart':
          await client.restartSession(session.session, options: _options);
        case 'stop':
          await client.stopSession(session.session, options: _options);
        case 'delete':
          await client.remove(session.session, options: _options);
      }
      if (mounted)
        setState(
          () => _versions.update(
            'session:${session.id}',
            (value) => value + 1,
            ifAbsent: () => 1,
          ),
        );
    });
  }
}

class _TerminalKeys extends StatefulWidget {
  const _TerminalKeys({
    required this.send,
    required this.showKeyboard,
    this.copy,
  });
  final VoidCallback? copy;
  final ValueChanged<rpc.AttachRequest> send;
  final VoidCallback showKeyboard;

  @override
  State<_TerminalKeys> createState() => _TerminalKeysState();
}

class _TerminalKeysState extends State<_TerminalKeys> {
  bool _control = false;

  void _send(rpc.Key_Kind kind, [String? character]) {
    widget.send(
      rpc.AttachRequest(
        key: rpc.Key(kind: kind, character: character, ctrl: _control),
      ),
    );
    if (_control) setState(() => _control = false);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff1b1d22),
    child: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              _key('Esc', () => _send(rpc.Key_Kind.ESCAPE)),
              _key(
                'Ctrl',
                () => setState(() => _control = !_control),
                selected: _control,
              ),
              _key('Tab', () => _send(rpc.Key_Kind.TAB)),
              _key('←', () => _send(rpc.Key_Kind.LEFT)),
              _key('↑', () => _send(rpc.Key_Kind.UP)),
              _key('↓', () => _send(rpc.Key_Kind.DOWN)),
              _key('→', () => _send(rpc.Key_Kind.RIGHT)),
              if (_control) _key('C', () => _send(rpc.Key_Kind.CHARACTER, 'c')),
              for (final symbol in ['/', '-', '~', '|', '&'])
                _key(symbol, () => _send(rpc.Key_Kind.CHARACTER, symbol)),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Copy selection',
              icon: const Icon(CupertinoIcons.doc_on_doc),
              onPressed: widget.copy,
            ),
            IconButton(
              tooltip: 'Paste',
              icon: const Icon(CupertinoIcons.doc_on_clipboard),
              onPressed: () async {
                final text = (await Clipboard.getData(
                  Clipboard.kTextPlain,
                ))?.text;
                if (mounted && text != null && text.isNotEmpty)
                  widget.send(rpc.AttachRequest(text: text));
              },
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Show keyboard',
              onPressed: widget.showKeyboard,
              icon: const Icon(CupertinoIcons.keyboard),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(
                onPressed: () => _send(rpc.Key_Kind.ENTER),
                child: const Icon(CupertinoIcons.return_icon),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _key(String label, VoidCallback onPressed, {bool selected = false}) =>
      Padding(
        padding: const EdgeInsets.only(right: 4),
        child: FilledButton.tonal(
          style: FilledButton.styleFrom(
            backgroundColor: selected
                ? Theme.of(context).colorScheme.primaryContainer
                : const Color(0xff30333b),
            minimumSize: const Size(40, 40),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          onPressed: onPressed,
          child: Text(label),
        ),
      );
}
