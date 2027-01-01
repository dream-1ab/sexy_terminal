import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/entities/terminal_appearance.dart';
import 'package:sexy_terminal/state/app_state.dart';

class LauncherSettings extends StatefulWidget {
  const LauncherSettings();

  @override
  State<LauncherSettings> createState() => _LauncherSettingsState();
}

class _LauncherSettingsState extends State<LauncherSettings> {
  String _themeQuery = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final appearance = state.globalAppearance;
    final matching = state.themePresets.where(
      (preset) => preset.name.toLowerCase().contains(_themeQuery),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: appearance.theme.background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '❯ pwd\n~/Projects\n❯ │',
            style: TextStyle(
              fontFamily: appearance.fontFamily,
              fontSize: appearance.mobileFontSize,
              color: appearance.theme.foreground,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search color themes',
            prefixIcon: Icon(CupertinoIcons.search),
          ),
          onChanged: (value) =>
              setState(() => _themeQuery = value.trim().toLowerCase()),
        ),
        RadioGroup<String>(
          groupValue: state.globalThemeId,
          onChanged: (id) {
            if (id != null) unawaited(state.selectGlobalTheme(id));
          },
          child: Column(
            children: [
              for (final preset in matching.take(12))
                RadioListTile<String>(
                  value: preset.id,
                  title: Text(preset.name),
                ),
              if (matching.isEmpty) const Text('No matching themes'),
            ],
          ),
        ),
        ListTile(
          title: const Text('Terminal font size'),
          subtitle: Text('${appearance.mobileFontSize.round()} px'),
        ),
        Slider(
          value: appearance.mobileFontSize,
          min: TerminalAppearanceProfile.mobileMinFontSize,
          max: TerminalAppearanceProfile.mobileMaxFontSize,
          divisions: 8,
          label: '${appearance.mobileFontSize.round()} px',
          onChanged: (value) => unawaited(
            state.updateGlobalAppearance(appearance.copyWith(fontSize: value)),
          ),
        ),
      ],
    );
  }
}
