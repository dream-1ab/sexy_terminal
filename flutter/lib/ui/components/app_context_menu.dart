import 'package:flutter/material.dart';
import 'package:macos_ui/macos_ui.dart';

class AppContextMenuAction {
  const AppContextMenuAction({
    required this.label,
    required this.onSelected,
    this.icon,
    this.destructive = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onSelected;
  final IconData? icon;
  final bool destructive, enabled;
}

void showAppContextMenu(
  BuildContext context, {
  required Offset globalPosition,
  required List<AppContextMenuAction> actions,
}) {
  final overlay = Overlay.of(context);
  final localPosition = (overlay.context.findRenderObject() as RenderBox)
      .globalToLocal(globalPosition);
  late final OverlayEntry entry;
  void dismiss() => entry.remove();

  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: dismiss,
          ),
        ),
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _ContextMenuLayout(localPosition),
            child: _AppContextMenu(
              actions: actions,
              onSelected: (action) {
                dismiss();
                action.onSelected();
              },
            ),
          ),
        ),
      ],
    ),
  );
  overlay.insert(entry);
}

class _ContextMenuLayout extends SingleChildLayoutDelegate {
  const _ContextMenuLayout(this.anchor);

  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: (constraints.maxWidth - 12).clamp(0, double.infinity),
        maxHeight: (constraints.maxHeight - 12).clamp(0, double.infinity),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (anchor.dx - childSize.width).clamp(6.0, size.width - childSize.width - 6),
    (anchor.dy + 6).clamp(6.0, size.height - childSize.height - 6),
  );

  @override
  bool shouldRelayout(_ContextMenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor;
}

class ContextMenuButton extends StatelessWidget {
  const ContextMenuButton({
    super.key,
    required this.onPressedAt,
    this.horizontal = false,
  });

  final bool horizontal;

  final ValueChanged<Offset> onPressedAt;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (details) => onPressedAt(details.globalPosition),
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(horizontal ? Icons.more_horiz : Icons.more_vert, size: 16),
      ),
    ),
  );
}

class _AppContextMenu extends StatelessWidget {
  const _AppContextMenu({required this.actions, required this.onSelected});

  final List<AppContextMenuAction> actions;
  final ValueChanged<AppContextMenuAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    final hasIcons = actions.any((action) => action.icon != null);
    return Material(
      color: const Color(0xff292929),
      elevation: 10,
      shadowColor: const Color(0x99000000),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xff424242)),
        borderRadius: BorderRadius.circular(6),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(4),
        child: IntrinsicWidth(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 172),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, action) in actions.indexed) ...[
                  if (index > 0 &&
                      action.destructive &&
                      !actions[index - 1].destructive)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      child: ColoredBox(
                        color: Color(0xff424242),
                        child: SizedBox(height: 1),
                      ),
                    ),
                  InkWell(
                    borderRadius: BorderRadius.circular(4),
                    hoverColor: const Color(0xff184b90),
                    onTap: action.enabled ? () => onSelected(action) : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 5,
                      ),
                      child: Row(
                        children: [
                          if (hasIcons) ...[
                            SizedBox(
                              width: 14,
                              child: action.icon == null
                                  ? null
                                  : Icon(
                                      action.icon,
                                      size: 13,
                                      color: _foreground(action),
                                    ),
                            ),
                            const SizedBox(width: 7),
                          ],
                          Expanded(
                            child: Text(
                              action.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.body.copyWith(
                                fontSize: 12,
                                color: _foreground(action),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _foreground(AppContextMenuAction action) {
    if (!action.enabled) return const Color(0xff838383);
    if (action.destructive) return const Color(0xfff09595);
    return const Color(0xffeeeeee);
  }
}
