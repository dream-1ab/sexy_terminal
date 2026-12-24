import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

class FormTextField extends StatelessWidget {
  const FormTextField({
    super.key,
    required this.controller,
    required this.enabled,
    this.placeholder,
    this.maxLines = 1,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? placeholder;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : 0.6,
    child: MacosTextField(
      controller: controller,
      placeholder: placeholder,
      maxLines: maxLines,
      readOnly: !enabled,
      onSubmitted: enabled ? onSubmitted : null,
    ),
  );
}
