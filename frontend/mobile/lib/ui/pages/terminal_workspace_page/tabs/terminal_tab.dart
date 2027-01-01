import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;
import 'package:sexy_terminal/entities/terminal_theme_preset.dart';
import 'package:sexy_terminal/ui/pages/terminal_workspace_page/tabs/terminal/terminal_pane.dart';

import '../workspace_tab.dart';

class TerminalTab extends WorkspaceTab {
  const TerminalTab({
    required this.connection,
    required this.session,
    required this.version,
    required this.onRunningChanged,
    required this.options,
    required this.onChange,
  });

  final DaemonConnection connection;
  final rpc.SessionInfo session;
  final int version;
  final ValueChanged<bool> onRunningChanged;
  final CallOptions options;
  final Future<void> Function(Future<void> Function()) onChange;

  static String idFor(String sessionId) => 'session:$sessionId';

  @override
  String get id => idFor(session.id);

  @override
  String get title => session.session.name;

  @override
  IconData get icon => Icons.terminal;

  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      tooltip: 'Terminal actions',
      onPressed: () => _showActions(context),
      icon: const Icon(CupertinoIcons.ellipsis),
    ),
  ];

  @override
  Widget buildPane(BuildContext context) => TerminalPane(
    key: ValueKey((id, version)),
    connection: connection,
    session: session.session,
    initiallyRunning: session.running,
    themePreset: _sessionTheme(),
    mobile: true,
    onRunningChanged: onRunningChanged,
    controls: (_, send, keyboard, copy) =>
        _TerminalKeys(send: send, showKeyboard: keyboard, copy: copy),
  );

  TerminalThemePreset? _sessionTheme() {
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

  Future<void> _showActions(BuildContext context) async {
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
    if (!context.mounted || action == null) return;
    await onChange(() async {
      final client = connection.client;
      switch (action) {
        case 'restart':
          await client.restartSession(session.session, options: options);
        case 'stop':
          await client.stopSession(session.session, options: options);
        case 'delete':
          await client.remove(session.session, options: options);
      }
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
