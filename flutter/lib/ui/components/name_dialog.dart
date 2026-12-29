import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  required String label,
  String? initialValue,
  bool trim = false,
}) => showMacosSheet<String>(
  context: context,
  builder: (_) => _NameDialog(
    title: title,
    label: label,
    initialValue: initialValue,
    trim: trim,
  ),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.trim,
  });

  final String title, label;
  final String? initialValue;
  final bool trim;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initialValue);

  void _save() {
    final name = widget.trim ? _name.text.trim() : _name.text;
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: MacosSheet(
      insetPadding: const EdgeInsets.all(16),
      child: SizedBox(
        width: 360,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: MacosTheme.of(context).typography.headline,
              ),
              const SizedBox(height: 12),
              Text(widget.label),
              const SizedBox(height: 4),
              MacosTextField(
                controller: _name,
                autofocus: true,
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PushButton(
                    controlSize: ControlSize.regular,
                    secondary: true,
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
      ),
    ),
  );
}
