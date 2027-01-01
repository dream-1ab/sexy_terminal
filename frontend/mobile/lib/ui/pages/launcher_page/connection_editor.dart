import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/entities/exported_connection.dart';
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/transport/transporter.dart';

import '../../../transport/ssh_credentials.dart';
import 'connection_import.dart';

Future<String?> editConnection(
  BuildContext context,
  ConnectionGroup? group,
) async {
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
    if (!context.mounted || setup == null) return null;
    if (setup != ConnectionSetup.direct) {
      imported = await importConnection(context, setup);
      if (!context.mounted || imported == null) return null;
    }
  }
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => _ConnectionEditor(group: group, imported: imported),
    ),
  );
}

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
