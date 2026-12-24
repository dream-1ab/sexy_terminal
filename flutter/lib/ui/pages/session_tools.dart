import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' show SelectableText;
import 'package:flutter/widgets.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:macos_ui/macos_ui.dart';
import 'package:grpc/grpc.dart' show CallOptions;

import '../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../components/form_text_field.dart';

const _options = Duration(seconds: 8);

Future<void> editSessionProfile(
  BuildContext context,
  rpc.TerminalDaemonClient client,
  rpc.SessionRef session,
) async {
  try {
    final settings = await client.getSessionProfile(
      session,
      options: CallOptions(timeout: _options),
    );
    if (!context.mounted) return;
    await showMacosSheet<void>(
      context: context,
      builder: (_) => _ProfileEditor(client: client, settings: settings),
    );
  } catch (error) {
    if (context.mounted) {
      await showMacosAlertDialog<void>(
        context: context,
        builder: (context) => MacosAlertDialog(
          appIcon: const MacosIcon(
            CupertinoIcons.exclamationmark_triangle,
            size: 36,
          ),
          title: const Text('Could not load session profile'),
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
}

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({required this.client, required this.settings});
  final rpc.TerminalDaemonClient client;
  final rpc.SessionSettings settings;

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  late final _program = TextEditingController(text: widget.settings.program);
  late final _directory = TextEditingController(
    text: widget.settings.workingDirectory,
  );
  late final _args = TextEditingController(
    text: const JsonEncoder.withIndent('  ')
        .convert(widget.settings.args.toList()),
  );
  late final _environment = [
    for (final entry in widget.settings.environment.entries)
      _EnvironmentEntry(entry.key, entry.value),
  ];
  late final _startup = TextEditingController(
    text: widget.settings.startupInput.join('\n'),
  );
  late final _delay = TextEditingController(
    text: widget.settings.delayMs.toString(),
  );
  late var _autoStart = widget.settings.autoStart;
  late var _restart = widget.settings.restart;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final args = (jsonDecode(_args.text) as List).cast<String>();
      final env = <String, String>{};
      for (final entry in _environment) {
        final key = entry.key.trim();
        if (key.isEmpty || key.contains('=') || key.contains('\u0000')) {
          throw const FormatException(
            'Enter a valid environment variable key.',
          );
        }
        if (env.containsKey(key)) {
          throw FormatException('Duplicate environment variable: $key');
        }
        if (entry.value.contains('\u0000')) {
          throw FormatException('The value for $key contains a NUL character.');
        }
        env[key] = entry.value;
      }
      final delay = int.tryParse(_delay.text);
      if (_restart != rpc.SessionSettings_Restart.NEVER &&
          (delay == null || delay < 0)) {
        throw const FormatException('Enter a nonnegative restart delay.');
      }
      final startup = _startup.text.replaceAll('\r\n', '\n');
      await widget.client.updateSessionProfile(
        rpc.SessionSettings(
          session: widget.settings.session,
          program: _program.text.trim().isEmpty ? null : _program.text.trim(),
          workingDirectory: _directory.text.trim().isEmpty
              ? null
              : _directory.text.trim(),
          args: args,
          environment: env.entries,
          startupInput: startup.isEmpty ? [] : startup.split('\n'),
          autoStart: _autoStart,
          restart: _restart,
          delayMs: Int64(
            _restart == rpc.SessionSettings_Restart.NEVER ? 0 : delay!,
          ),
        ),
        options: CallOptions(timeout: _options),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted)
        setState(() {
          _saving = false;
          _error = '$error';
        });
    }
  }

  @override
  Widget build(BuildContext context) => MacosSheet(
    child: SizedBox(
      width: 540,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Edit ${widget.settings.session.name}',
              style: MacosTheme.of(context).typography.title2,
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field(_program, 'Program (empty uses default shell)'),
                    _field(_directory, 'Working directory'),
                    _field(_args, 'Arguments (JSON array)', lines: 3),
                    _environmentFields(),
                    _field(
                      _startup,
                      'Startup commands (one per line)',
                      lines: 4,
                    ),
                    Row(
                      children: [
                        Expanded(child: Text('Start when the daemon starts')),
                        MacosSwitch(
                          value: _autoStart,
                          onChanged: _saving
                              ? null
                              : (value) => setState(() => _autoStart = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Expanded(child: Text('Restart policy')),
                        MacosPopupButton<rpc.SessionSettings_Restart>(
                          value: _restart,
                          items: const [
                            MacosPopupMenuItem(
                              value: rpc.SessionSettings_Restart.NEVER,
                              child: Text('Never'),
                            ),
                            MacosPopupMenuItem(
                              value: rpc.SessionSettings_Restart.ON_FAILURE,
                              child: Text('On failure'),
                            ),
                            MacosPopupMenuItem(
                              value: rpc.SessionSettings_Restart.ALWAYS,
                              child: Text('Always'),
                            ),
                          ],
                          onChanged: _saving
                              ? null
                              : (value) {
                                  if (value != null)
                                    setState(() => _restart = value);
                                },
                        ),
                      ],
                    ),
                    if (_restart != rpc.SessionSettings_Restart.NEVER)
                      _field(_delay, 'Restart delay (ms)'),
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Changes apply the next time the terminal starts.',
                      ),
                    ),
                    if (_error case final error?) SelectableText(error),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PushButton(
                  controlSize: ControlSize.regular,
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                PushButton(
                  controlSize: ControlSize.regular,
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving…' : 'Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _environmentFields() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Environment variables')),
            PushButton(
              controlSize: ControlSize.small,
              onPressed: _saving
                  ? null
                  : () => setState(() {
                      _environment.add(_EnvironmentEntry('', ''));
                    }),
              child: const Text('Add variable'),
            ),
          ],
        ),
        if (_environment.isNotEmpty) ...[
          const SizedBox(height: 4),
          SizedBox(
            height: (_environment.length.clamp(1, 4) * 34).toDouble(),
            child: ListView.builder(
              primary: false,
              itemExtent: 34,
              itemCount: _environment.length,
              itemBuilder: (context, index) {
                final entry = _environment[index];
                return Row(
                  key: ObjectKey(entry),
                  children: [
                    Expanded(
                      child: FormTextField(
                        controller: entry.keyController,
                        placeholder: 'Key',
                        enabled: !_saving,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FormTextField(
                        controller: entry.valueController,
                        placeholder: 'Value',
                        enabled: !_saving,
                      ),
                    ),
                    MacosIconButton(
                      icon: const MacosIcon(CupertinoIcons.minus_circle),
                      onPressed: _saving
                          ? null
                          : () {
                              setState(() => _environment.remove(entry));
                              // The fields release their controllers on the next build.
                              WidgetsBinding.instance.addPostFrameCallback(
                                (_) => entry.dispose(),
                              );
                            },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label),
        const SizedBox(height: 4),
        FormTextField(
          controller: controller,
          enabled: !_saving,
          maxLines: lines,
        ),
      ],
    ),
  );

  @override
  void dispose() {
    for (final controller in [_program, _directory, _args, _startup, _delay]) {
      controller.dispose();
    }
    for (final entry in _environment) {
      entry.dispose();
    }
    super.dispose();
  }
}

class _EnvironmentEntry {
  _EnvironmentEntry(String key, String value)
    : keyController = TextEditingController(text: key),
      valueController = TextEditingController(text: value);

  final TextEditingController keyController, valueController;

  String get key => keyController.text;
  String get value => valueController.text;

  void dispose() {
    keyController.dispose();
    valueController.dispose();
  }
}

class SessionNameSheet extends StatefulWidget {
  const SessionNameSheet({super.key, required this.initialName});

  final String initialName;

  @override
  State<SessionNameSheet> createState() => _SessionNameSheetState();
}

class _SessionNameSheetState extends State<SessionNameSheet> {
  late final _name = TextEditingController(text: widget.initialName);

  void _save() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MacosSheet(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Rename terminal',
            style: MacosTheme.of(context).typography.headline,
          ),
          const SizedBox(height: 12),
          MacosTextField(
            controller: _name,
            placeholder: 'Terminal name',
            autofocus: true,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: _save,
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
