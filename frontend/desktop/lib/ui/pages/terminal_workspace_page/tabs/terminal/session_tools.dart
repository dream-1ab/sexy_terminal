import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' show SelectableText;
import 'package:flutter/widgets.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:macos_ui/macos_ui.dart';
import 'package:grpc/grpc.dart' show CallOptions;

import '../../../../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../../../../widgets/form_text_field.dart';
import '../../../../widgets/sectioned_dialog.dart';
import '../../../../widgets/terminal_theme_gallery.dart';
import '../../../../widgets/terminal_theme_preview.dart';
import '../../../../../entities/terminal_appearance.dart';
import '../../../../../entities/terminal_theme_preset.dart';

const _options = Duration(seconds: 8);

Future<void> editSessionProfile(
  BuildContext context,
  rpc.TerminalDaemonClient client,
  rpc.SessionInfo session, {
  required List<TerminalThemePreset> presets,
  required TerminalThemePreset? theme,
  required String globalThemeId,
  required TerminalAppearanceProfile appearance,
  required ValueChanged<rpc.SessionInfo> onUpdated,
}) async {
  try {
    final settings = await client.getSessionProfile(
      session.session,
      options: CallOptions(timeout: _options),
    );
    if (!context.mounted) return;
    await showSectionedDialog<void>(
      context: context,
      builder: (_) => _ProfileEditor(
        client: client,
        settings: settings,
        session: session,
        presets: presets,
        theme: theme,
        globalThemeId: globalThemeId,
        appearance: appearance,
        onUpdated: onUpdated,
      ),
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
  const _ProfileEditor({
    required this.client,
    required this.settings,
    required this.session,
    required this.presets,
    required this.theme,
    required this.globalThemeId,
    required this.appearance,
    required this.onUpdated,
  });
  final rpc.TerminalDaemonClient client;
  final rpc.SessionSettings settings;
  final rpc.SessionInfo session;
  final List<TerminalThemePreset> presets;
  final TerminalThemePreset? theme;
  final String globalThemeId;
  final TerminalAppearanceProfile appearance;
  final ValueChanged<rpc.SessionInfo> onUpdated;

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  late var _session = widget.session;
  late final _name = TextEditingController(text: _session.session.name);
  late var _theme = widget.theme;
  var _themeChanged = false;
  late final _program = TextEditingController(text: widget.settings.program);
  late final _directory = TextEditingController(
    text: widget.settings.workingDirectory,
  );
  late final _args = TextEditingController(
    text: jsonEncode(widget.settings.args.toList()),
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
      final name = _name.text.trim();
      if (name.isEmpty ||
          name.contains('/') ||
          name.runes.any((rune) => rune < 32 || (rune >= 127 && rune <= 159))) {
        throw const FormatException(
          'Enter a tab name without slashes or control characters.',
        );
      }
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
          session: _session.session,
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
      if (name != _session.session.name) {
        _session = await widget.client.renameSession(
          rpc.RenameSessionRequest(session: _session.session, newName: name),
          options: CallOptions(timeout: _options),
        );
        if (mounted) widget.onUpdated(_session);
      }
      if (_themeChanged) {
        final listing = await widget.client.list(
          rpc.Empty(),
          options: CallOptions(timeout: _options),
        );
        final latest = listing.sessions.firstWhere(
          (entry) =>
              entry.id == _session.id &&
              entry.session.workspace == _session.session.workspace,
        );
        final metadata = latest.metadata.json.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(latest.metadata.json) as Map<String, dynamic>;
        if (_theme case final theme?) {
          metadata['terminalTheme'] = theme.toJson();
        } else {
          metadata.remove('terminalTheme');
        }
        final encoded = rpc.ProfileMetadata(json: jsonEncode(metadata));
        await widget.client.updateSessionMetadata(
          rpc.UpdateSessionMetadataRequest(
            session: latest.session,
            metadata: encoded,
          ),
          options: CallOptions(timeout: _options),
        );
        _session = latest..metadata = encoded;
        if (mounted) widget.onUpdated(_session);
      }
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
  Widget build(BuildContext context) => SectionedDialog(
    title: 'Edit terminal',
    canClose: !_saving,
    sections: [
      DialogSection('General', [
        _field(_name, 'Tab name'),
        _field(_directory, 'Working directory'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _field(_program, 'Program (empty uses default shell)'),
            ),
            const SizedBox(width: 10),
            Expanded(child: _field(_args, 'Arguments (JSON array)')),
          ],
        ),
        _field(_startup, 'Startup commands (one per line)', lines: 4),
        const Text(
          'The tab name changes on save. Launch settings apply on the next start.',
        ),
      ]),
      DialogSection('Color theme', [
        Text(_theme?.name ?? 'Use global theme'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: _saving
                  ? null
                  : () async {
                      final preset = await showTerminalThemeGallery(
                        context,
                        presets: widget.presets,
                        selectedPresetId: _theme?.id ?? widget.globalThemeId,
                      );
                      if (!mounted || preset == null) return;
                      setState(() {
                        _theme = preset;
                        _themeChanged = true;
                      });
                    },
              child: const Text('Choose theme…'),
            ),
            PushButton(
              controlSize: ControlSize.regular,
              secondary: true,
              onPressed: _saving || _theme == null
                  ? null
                  : () => setState(() {
                      _theme = null;
                      _themeChanged = true;
                    }),
              child: const Text('Use global theme'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TerminalThemePreview(
          appearance: widget.appearance.copyWith(theme: _theme?.theme),
        ),
      ]),
      DialogSection('Environment', [_environmentFields()]),
      DialogSection('Daemon', [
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
                      if (value != null) setState(() => _restart = value);
                    },
            ),
          ],
        ),
        if (_restart != rpc.SessionSettings_Restart.NEVER)
          _field(_delay, 'Restart delay (ms)'),
      ]),
    ],
    status: _error == null ? null : SelectableText(_error!),
    actions: [
      PushButton(
        controlSize: ControlSize.regular,
        secondary: true,
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      PushButton(
        controlSize: ControlSize.regular,
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : 'Save changes'),
      ),
    ],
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
    for (final controller in [
      _name,
      _program,
      _directory,
      _args,
      _startup,
      _delay,
    ]) {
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
