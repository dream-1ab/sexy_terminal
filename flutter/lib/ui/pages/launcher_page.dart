import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../daemon/connection.dart';
import '../components/form_text_field.dart';
import '../components/launcher_controls.dart';
import '../../terminal_appearance.dart';
import '../components/sectioned_dialog.dart';
import '../components/terminal_theme_gallery.dart';
import '../components/terminal_theme_preview.dart';
import 'connection_list.dart';

class LauncherPage extends StatefulWidget {
  const LauncherPage({super.key, required this.onOpenWorkspace});

  final ValueChanged<DaemonWorkspace> onOpenWorkspace;

  @override
  State<LauncherPage> createState() => _LauncherPageState();
}

class _LauncherPageState extends State<LauncherPage> {
  bool _showOverview = true;
  bool _compactRows = false;

  Future<void> _settings() async {
    final state = context.read<AppState>();
    final appearance = state.globalAppearance;
    var themeId = state.globalThemeId;
    var showOverview = _showOverview;
    var compactRows = _compactRows;
    final family = TextEditingController(text: appearance.fontFamily);
    final size = TextEditingController(text: appearance.fontSize.toString());
    String? error;
    try {
      final saved = await showSectionedDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, update) => SectionedDialog(
            title: 'Settings',
            sections: [
              DialogSection('Appearance', [
                _AppearanceSetting(
                  'Terminal font',
                  FormTextField(
                    controller: family,
                    enabled: true,
                    placeholder: 'Font family',
                  ),
                ),
                _AppearanceSetting(
                  'Font size',
                  FormTextField(
                    controller: size,
                    enabled: true,
                    placeholder: 'Font size in points',
                  ),
                ),
                const _AppearanceSetting('App theme', Text('Default Dark')),
                const SizedBox(height: 12),
                _TerminalPreview(
                  appearance: appearance,
                  family: family,
                  size: size,
                ),
              ]),
              DialogSection('Color theme', [
                Text(
                  state.themePresets
                          .where((preset) => preset.id == themeId)
                          .firstOrNull
                          ?.name ??
                      'Custom',
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PushButton(
                    controlSize: ControlSize.regular,
                    onPressed: () async {
                      final selected = await showTerminalThemeGallery(
                        context,
                        presets: state.themePresets,
                        selectedPresetId: themeId,
                      );
                      if (selected != null && context.mounted) {
                        update(() => themeId = selected.id);
                      }
                    },
                    child: const Text('Choose terminal theme…'),
                  ),
                ),
                const SizedBox(height: 12),
                _TerminalPreview(
                  appearance: appearance.copyWith(
                    theme: state.themePresets
                        .where((preset) => preset.id == themeId)
                        .firstOrNull
                        ?.theme,
                  ),
                  family: family,
                  size: size,
                ),
              ]),
              DialogSection('Launcher', [
                _LauncherToggle(
                  label: 'Show system overview',
                  value: showOverview,
                  onChanged: (value) => update(() => showOverview = value),
                ),
                _LauncherToggle(
                  label: 'Compact workspace rows',
                  value: compactRows,
                  onChanged: (value) => update(() => compactRows = value),
                ),
              ]),
            ],
            status: error == null ? null : Text(error!),
            actions: [
              PushButton(
                controlSize: ControlSize.regular,
                secondary: true,
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: () {
                  final parsed = double.tryParse(size.text);
                  if (parsed == null || !parsed.isFinite || parsed <= 0) {
                    update(() => error = 'Enter a positive font size.');
                    return;
                  }
                  Navigator.pop(context, true);
                },
                child: const Text('Save changes'),
              ),
            ],
          ),
        ),
      );
      if (saved != true || !mounted) return;
      final fontFamily = family.text.trim();
      final fontSize = double.parse(size.text);
      setState(() {
        _showOverview = showOverview;
        _compactRows = compactRows;
      });
      if (themeId != state.globalThemeId) {
        await state.selectGlobalTheme(themeId);
      }
      if (fontFamily != appearance.fontFamily ||
          fontSize != appearance.fontSize) {
        await state.updateGlobalAppearance(
          state.globalAppearance.copyWith(
            fontFamily: fontFamily.isEmpty ? 'monospace' : fontFamily,
            fontSize: fontSize,
          ),
        );
      }
    } finally {
      family.dispose();
      size.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => MacosWindow(
    disableWallpaperTinting: true,
    child: MacosScaffold(
      backgroundColor: launcherBackground,
      children: [
        ContentArea(
          builder: (_, _) => ConnectionList(
            onOpen: widget.onOpenWorkspace,
            onSettings: _settings,
            showOverview: _showOverview,
            compactRows: _compactRows,
          ),
        ),
      ],
    ),
  );
}

class _LauncherToggle extends StatelessWidget {
  const _LauncherToggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        MacosCheckbox(value: value, onChanged: onChanged),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
      ],
    ),
  );
}

class _AppearanceSetting extends StatelessWidget {
  const _AppearanceSetting(this.label, this.control);

  final String label;
  final Widget control;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Flexible(child: SizedBox(width: 180, child: control)),
      ],
    ),
  );
}

class _TerminalPreview extends StatelessWidget {
  const _TerminalPreview({
    required this.appearance,
    required this.family,
    required this.size,
  });

  final TerminalAppearanceProfile appearance;
  final TextEditingController family, size;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([family, size]),
    builder: (context, _) {
      final parsed = double.tryParse(size.text);
      return TerminalThemePreview(
        appearance: appearance.copyWith(
          fontFamily: family.text.trim(),
          fontSize: parsed != null && parsed.isFinite
              ? parsed.clamp(8, 28)
              : appearance.fontSize,
        ),
      );
    },
  );
}
