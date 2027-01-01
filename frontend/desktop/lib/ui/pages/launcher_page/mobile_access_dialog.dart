import 'dart:convert';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:material_ui/material_ui.dart' show SelectableText;
import 'package:qr_flutter/qr_flutter.dart';

import '../../../daemon/connection.dart';
import '../../../transport/mobile_access.dart';
import '../../widgets/form_text_field.dart';
import '../../widgets/launcher_controls.dart';
import '../../widgets/sectioned_dialog.dart';

Future<void> showMobileAccess(
  BuildContext context,
  ConnectionProfile profile,
) => showSectionedDialog<void>(
  context: context,
  builder: (_) => _MobileAccessDialog(access: MobileAccess(profile)),
);

class _MobileAccessDialog extends StatefulWidget {
  const _MobileAccessDialog({required this.access});
  final MobileAccess access;

  @override
  State<_MobileAccessDialog> createState() => _MobileAccessDialogState();
}

class _MobileAccessDialogState extends State<_MobileAccessDialog> {
  final _device = TextEditingController();
  final _host = TextEditingController();
  final _user = TextEditingController();
  final _port = TextEditingController(text: '22');
  String _password = _generatePassword();
  int _step = 0;

  static String _generatePassword() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20),
    ].join('-');
  }

  List<MobileAccessKey> _keys = [];
  ({MobileAccessKey key, String encrypted})? _exported;
  MobileAccessKey? _selectedKey;
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final keys = await widget.access.keys();
      if (!mounted) return;
      setState(() => _keys = keys);
      _suggestDeviceName();
      final endpoint = await widget.access.endpoint();
      if (!mounted) return;
      _host.text = widget.access.profile.remote ? endpoint.host : '';
      _user.text = endpoint.user;
      _port.text = endpoint.port.toString();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _suggestDeviceName() {
    final labels = _keys.map((key) => key.label).toSet();
    var number = 1;
    while (labels.contains('My mobile device $number')) {
      number++;
    }
    _device.text = 'My mobile device $number';
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      try {
        final keys = await widget.access.keys();
        if (mounted) setState(() => _keys = keys);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  Future<void> _export() async {
    final port = int.tryParse(_port.text.trim());
    if (_device.text.trim().isEmpty || port == null) {
      setState(() => _error = 'Enter a device name and valid SSH port.');
      return;
    }
    await _run(() async {
      final export = await widget.access.export(
        device: _device.text.trim(),
        host: _host.text.trim(),
        username: _user.text.trim(),
        port: port,
        passphrase: _password,
      );
      if (mounted)
        setState(() {
          _exported = export;
          _selectedKey = export.key;
          _step = 2;
        });
    });
  }

  Future<void> _save(String encrypted) async {
    try {
      final file = await getSaveLocation(
        suggestedName: 'sexy-terminal.connection.json',
      );
      if (file != null)
        await XFile.fromData(
          utf8.encode(encrypted),
          mimeType: 'application/json',
        ).saveTo(file.path);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  void dispose() {
    for (final controller in [_device, _host, _user, _port]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _qr(String value, {required double size}) => Center(
    child: QrImageView(
      data: value,
      size: size,
      padding: const EdgeInsets.all(16),
      backgroundColor: const Color(0xffffffff),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final encrypted = _exported?.encrypted;
    final exported = encrypted != null;
    final selected = _selectedKey;
    final revokeOnly =
        selected != null && selected.publicKey != _exported?.key.publicKey;
    final editable = !_busy && !exported;
    final section = revokeOnly
        ? DialogSection(selected.label, [
            const Text(
              'This device key is authorized on the SSH server. The desktop keeps its public key for revocation.',
            ),
            const SizedBox(height: 12),
            const Text(
              'Revoking this key blocks future SSH logins that use it.',
            ),
          ])
        : switch (_step) {
            0 => const DialogSection('How it works', [
              Text(
                'Mobile Access creates a separate SSH key for your phone and authorizes '
                'it on the SSH server. This computer keeps the public key so you can '
                'revoke access later.',
              ),
              SizedBox(height: 12),
              Text(
                'Choose a device name and an SSH address your phone can reach. '
                'Then use two QR codes to transfer the encrypted connection and its password.',
              ),
              SizedBox(height: 12),
              Text(
                'Keep the password separate from the encrypted configuration when '
                'sharing them. Anyone with both can use the device key.',
              ),
            ]),
            1 => DialogSection('Set up the device', [
              Text(
                widget.access.profile.remote
                    ? 'Use the SSH host, username, and port your phone can reach.'
                    : 'Enable SSH on this computer. On the same Wi-Fi network, enter '
                          'this computer’s LAN address so your phone can reach it.',
              ),
              const SizedBox(height: 8),
              FormTextField(
                controller: _device,
                enabled: editable,
                placeholder: 'Device name',
              ),
              FormTextField(
                controller: _host,
                enabled: editable,
                placeholder: 'SSH host reachable from your phone',
              ),
              Row(
                children: [
                  Expanded(
                    child: FormTextField(
                      controller: _user,
                      enabled: editable,
                      placeholder: 'SSH username',
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 80,
                    child: FormTextField(
                      controller: _port,
                      enabled: editable,
                      placeholder: 'SSH port',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Export password'),
              SelectableText(_password),
              Align(
                alignment: Alignment.centerLeft,
                child: PushButton(
                  controlSize: ControlSize.regular,
                  secondary: true,
                  onPressed: editable
                      ? () => setState(() => _password = _generatePassword())
                      : null,
                  child: const Text('Regenerate password'),
                ),
              ),
            ]),
            2 => DialogSection('Transfer the configuration', [
              const Text(
                'On your phone, open Sexy terminal → Add connection → Scan QR code. '
                'Scan this code, then click Next here when your phone shows Unlock connection.',
              ),
              const SizedBox(height: 8),
              _qr(encrypted!, size: 248),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: PushButton(
                  controlSize: ControlSize.regular,
                  secondary: true,
                  onPressed: () => _save(encrypted!),
                  child: const Text('Save encrypted file…'),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'To use the saved file, choose Import encrypted file on your phone.',
              ),
              const SizedBox(height: 8),
              const Text('Encrypted configuration'),
              SelectableText(encrypted!),
            ]),
            3 => DialogSection('Transfer the password', [
              const Text(
                'On your phone, tap Scan password on the Unlock connection screen '
                'and scan this code, or paste the password below. Tap Unlock, then connect.',
              ),
              const SizedBox(height: 8),
              _qr(_password, size: 200),
              const SizedBox(height: 12),
              const Text('Export password'),
              SelectableText(_password),
            ]),
            _ => throw StateError('Invalid export step'),
          };
    return SectionedDialog(
      title: 'Mobile Access',
      canClose: !_busy,
      sections: [
        if (revokeOnly)
          section
        else
          DialogSection(
            section.label,
            const [],
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ExportStepper(step: _step),
                Expanded(
                  child: ListView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.all(18),
                    children: [
                      Text(
                        section.label,
                        style: MacosTheme.of(context).typography.headline,
                      ),
                      const SizedBox(height: 12),
                      ...section.children,
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
      sidebar: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          LauncherNavigationRow(
            label: 'New export',
            selected: selected == null,
            onPressed: () {
              if (_busy) return;
              setState(() {
                if (_exported != null) {
                  _exported = null;
                  _password = _generatePassword();
                  _suggestDeviceName();
                  _step = 0;
                }
                _selectedKey = null;
                _error = null;
              });
            },
          ),
          const SizedBox(height: 12),
          const Text('Authorized devices'),
          if (_keys.isEmpty && !_busy) const Text('No device keys yet'),
          for (final key in _keys)
            LauncherNavigationRow(
              label: key.label,
              selected: selected?.publicKey == key.publicKey,
              onPressed: () {
                if (_busy) return;
                setState(() {
                  _selectedKey = key;
                  _error = null;
                });
              },
            ),
        ],
      ),
      status: _busy
          ? const Text('Working…')
          : _error == null
          ? null
          : SelectableText(_error!),
      actions: [
        if (selected != null)
          PushButton(
            controlSize: ControlSize.regular,
            secondary: true,
            onPressed: _busy
                ? null
                : () => _run(() async {
                    await widget.access.revoke(selected);
                    if (!mounted) return;
                    setState(() {
                      if (selected.publicKey == _exported?.key.publicKey) {
                        _exported = null;
                        _password = _generatePassword();
                        _step = 0;
                      } else {
                        _selectedKey = _exported?.key;
                        return;
                      }
                      _selectedKey = null;
                    });
                  }),
            child: const Text('Revoke'),
          ),
        if (!revokeOnly && _step > 0)
          PushButton(
            controlSize: ControlSize.regular,
            secondary: true,
            onPressed: _busy ? null : () => setState(() => _step--),
            child: const Text('Back'),
          ),
        if (!revokeOnly)
          PushButton(
            controlSize: ControlSize.regular,
            onPressed: _busy
                ? null
                : switch (_step) {
                    0 => () => setState(() => _step = 1),
                    1 => exported ? () => setState(() => _step = 2) : _export,
                    2 => () => setState(() => _step = 3),
                    _ => () => Navigator.pop(context),
                  },
            child: Text(_step == 3 ? 'Done' : 'Next'),
          ),
      ],
    );
  }
}

class _ExportStepper extends StatelessWidget {
  const _ExportStepper({required this.step});

  final int step;
  static const _labels = ['Overview', 'Device', 'Configuration', 'Password'];

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, label) in _labels.indexed) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsets.only(top: 11),
                child: ColoredBox(
                  color: index <= step ? launcherBlue : theme.dividerColor,
                  child: const SizedBox(width: 12, height: 1),
                ),
              ),
            Expanded(
              child: Semantics(
                selected: index == step,
                label:
                    'Step ${index + 1} of ${_labels.length}, $label${index < step ? ', completed' : ''}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Container(
                      width: 23,
                      height: 23,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: index <= step ? launcherBlue : launcherPanel,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        index < step ? '✓' : '${index + 1}',
                        style: theme.typography.caption1.copyWith(
                          color: index <= step ? const Color(0xffffffff) : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption1.copyWith(
                        fontWeight: index == step ? FontWeight.bold : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
