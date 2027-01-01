import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sexy_terminal/entities/exported_connection.dart';
import 'package:sexy_terminal/utils/connection_export.dart';

enum ConnectionSetup { direct, scan, file }

Future<ExportedConnection?> importConnection(
  BuildContext context,
  ConnectionSetup setup,
) async {
  try {
    String? payload;
    if (setup == ConnectionSetup.scan) {
      payload = await Navigator.of(
        context,
      ).push<String>(MaterialPageRoute(builder: (_) => const _ImportScanner()));
    } else {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Connection export',
            extensions: ['json'],
            uniformTypeIdentifiers: ['public.json'],
          ),
        ],
      );
      if (file == null) return null;
      if (await file.length() > 8192)
        throw const FormatException('SSH connection export is too large.');
      payload = await file.readAsString();
    }
    if (payload == null || !context.mounted) return null;
    return await showDialog<ExportedConnection>(
      context: context,
      builder: (_) => _UnlockExport(payload: payload!),
    );
  } catch (error) {
    if (context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Could not import connection'),
          content: SelectableText('$error'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
    return null;
  }
}

class _ImportScanner extends StatefulWidget {
  const _ImportScanner({this.password = false});
  final bool password;

  @override
  State<_ImportScanner> createState() => _ImportScannerState();
}

class _ImportScannerState extends State<_ImportScanner> {
  static final _generatedPassword = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );
  bool _accepted = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.password ? 'Scan export password' : 'Scan connection QR code',
      ),
    ),
    body: MobileScanner(
      onDetect: (capture) {
        if (_accepted) return;
        for (final barcode in capture.barcodes) {
          final value = barcode.rawValue;
          if (value != null &&
              (widget.password
                  ? _generatedPassword.hasMatch(value)
                  : value.length <= 8192 &&
                        value.startsWith('{"sexyTerminal":'))) {
            _accepted = true;
            Navigator.pop(context, value);
            return;
          }
        }
      },
    ),
  );
}

class _UnlockExport extends StatefulWidget {
  const _UnlockExport({required this.payload});
  final String payload;

  @override
  State<_UnlockExport> createState() => _UnlockExportState();
}

class _UnlockExportState extends State<_UnlockExport> {
  final _passphrase = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _scanPassword() async {
    final password = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _ImportScanner(password: true)),
    );
    if (mounted && password != null) {
      setState(() {
        _passphrase.text = password;
        _error = null;
      });
    }
  }

  Future<void> _unlock() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await decryptConnectionExport(
        widget.payload,
        _passphrase.text,
      );
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (mounted)
        setState(() {
          _busy = false;
          _error = '$error';
        });
    }
  }

  @override
  void dispose() {
    _passphrase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Unlock connection'),
    content: TextField(
      controller: _passphrase,
      autofocus: true,
      obscureText: true,
      enabled: !_busy,
      decoration: InputDecoration(
        labelText: 'Export passphrase',
        errorText: _error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : _scanPassword,
        child: const Text('Scan password'),
      ),
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _unlock,
        child: const Text('Unlock'),
      ),
    ],
  );
}
