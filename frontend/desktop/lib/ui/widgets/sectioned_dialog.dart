import 'package:material_ui/material_ui.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

import 'launcher_controls.dart';

/// Waits for the closing animation and removal of the dialog's widgets before
/// releasing resources owned by the caller.
Future<T?> showSectionedDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) async {
  ModalRoute<T>? route;
  final result = await showMacosSheet<T>(
    context: context,
    builder: (context) {
      route ??= ModalRoute.of<T>(context);
      return builder(context);
    },
  );
  await route?.completed;
  return result;
}

class DialogSection {
  const DialogSection(this.label, this.children, {this.body});

  final String label;
  final List<Widget> children;
  final Widget? body;
}

/// Shared layout for dialogs with a sidebar and a persistent action footer.
class SectionedDialog extends StatefulWidget {
  const SectionedDialog({
    super.key,
    required this.title,
    required this.sections,
    required this.actions,
    this.leadingAction,
    this.sidebar,
    this.status,
    this.canClose = true,
  }) : assert(sections.length > 0);

  final String title;
  final List<DialogSection> sections;
  final List<Widget> actions;
  final Widget? leadingAction;
  final Widget? sidebar;
  final Widget? status;
  final bool canClose;

  @override
  State<SectionedDialog> createState() => _SectionedDialogState();
}

class _SectionedDialogState extends State<SectionedDialog> {
  int _selected = 0;

  @override
  void didUpdateWidget(covariant SectionedDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    final label = oldWidget.sections[_selected].label;
    final next = widget.sections.indexWhere(
      (section) => section.label == label,
    );
    _selected = next < 0 ? 0 : next;
  }

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    return PopScope(
      canPop: widget.canClose,
      child: Center(
        child: MacosSheet(
          insetPadding: const EdgeInsets.all(16),
          backgroundColor: const Color(0xff242424),
          child: SizedBox(
            width: 740,
            height: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: theme.typography.headline,
                        ),
                      ),
                      MacosIconButton(
                        semanticLabel: 'Close',
                        icon: const MacosIcon(Icons.close, size: 14),
                        onPressed: widget.canClose
                            ? () => Navigator.of(context).maybePop()
                            : null,
                      ),
                    ],
                  ),
                ),
                ColoredBox(
                  color: theme.dividerColor,
                  child: const SizedBox(height: 1),
                ),
                Expanded(
                  child: Row(
                    children: [
                      if (widget.sidebar != null ||
                          widget.sections.length > 1) ...[
                        SizedBox(
                          width: widget.sidebar == null ? 152 : 184,
                          child: ColoredBox(
                            color: launcherSidebar,
                            child:
                                widget.sidebar ??
                                ListView(
                                  padding: const EdgeInsets.all(6),
                                  children: [
                                    for (final (index, section)
                                        in widget.sections.indexed)
                                      LauncherNavigationRow(
                                        label: section.label,
                                        selected: index == _selected,
                                        onPressed: () =>
                                            setState(() => _selected = index),
                                      ),
                                  ],
                                ),
                          ),
                        ),
                        ColoredBox(
                          color: theme.dividerColor,
                          child: const SizedBox(
                            width: 1,
                            height: double.infinity,
                          ),
                        ),
                      ],
                      Expanded(
                        child: ColoredBox(
                          color: launcherBackground,
                          child:
                              widget.sections[_selected].body ??
                              ListView(
                                key: PageStorageKey(
                                  widget.sections[_selected].label,
                                ),
                                padding: const EdgeInsets.all(18),
                                children: [
                                  Text(
                                    widget.sections[_selected].label,
                                    style: theme.typography.headline,
                                  ),
                                  const SizedBox(height: 12),
                                  ...widget.sections[_selected].children,
                                ],
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                ColoredBox(
                  color: theme.dividerColor,
                  child: const SizedBox(height: 1),
                ),
                if (widget.status case final status?)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 70),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                      child: status,
                    ),
                  ),
                if (widget.actions.isNotEmpty || widget.leadingAction != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ?widget.leadingAction,
                        const Spacer(),
                        Wrap(spacing: 8, children: widget.actions),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
