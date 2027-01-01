import 'package:xterm/xterm.dart';

import '../utils/terminal_theme_codec.dart';

class TerminalThemePreset {
  const TerminalThemePreset({
    required this.id,
    required this.name,
    required this.theme,
    this.author,
    this.variant,
    this.source,
    this.userDefined = false,
  });

  final String id;
  final String name;
  final TerminalTheme theme;
  final String? author;
  final String? variant;
  final String? source;
  final bool userDefined;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'author': author,
    'variant': variant,
    'source': source,
    'theme': terminalThemeToJson(theme),
  };

  factory TerminalThemePreset.fromJson(
    Map<String, dynamic> json, {
    bool userDefined = true,
  }) => TerminalThemePreset(
    id: json['id'] as String,
    name: json['name'] as String,
    author: json['author'] as String?,
    variant: json['variant'] as String?,
    source: json['source'] as String?,
    userDefined: userDefined,
    theme: terminalThemeFromJson(
      (json['theme'] as Map?)?.cast<String, dynamic>() ?? json,
    ),
  );
}
