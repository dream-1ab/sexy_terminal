import 'package:flutter/widgets.dart';

import '../../entities/terminal_appearance.dart';
import 'launcher_controls.dart';

class TerminalThemePreview extends StatelessWidget {
  const TerminalThemePreview({super.key, required this.appearance});

  final TerminalAppearanceProfile appearance;

  @override
  Widget build(BuildContext context) {
    final theme = appearance.theme;
    final prompt = TextStyle(color: theme.green);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.background,
        border: Border.all(color: launcherBorder),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '❯ ', style: prompt),
            const TextSpan(text: 'pwd\n~/Projects\n'),
            TextSpan(text: '❯ │', style: prompt),
          ],
        ),
        style: TextStyle(
          color: theme.foreground,
          fontFamily: appearance.fontFamily,
          fontFamilyFallback: appearance.fontFamilyFallback,
          fontSize: appearance.fontSize,
          height: appearance.lineHeight,
        ),
      ),
    );
  }
}
