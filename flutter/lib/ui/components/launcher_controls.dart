import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

const launcherBackground = Color(0xff141414);
const launcherSidebar = Color(0xff292929);
const launcherPanel = Color(0xff1e1e1e);
const launcherBorder = Color(0xff383838);
const launcherBlue = Color(0xff155bbb);
const launcherLink = Color(0xff58baff);
const launcherGreen = Color(0xff78da96);

class LauncherLink extends StatelessWidget {
  const LauncherLink(this.label, {super.key, this.icon, this.onPressed});

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MacosIconButton(
    backgroundColor: const Color(0x00000000),
    disabledColor: const Color(0x00000000),
    boxConstraints: const BoxConstraints(minHeight: 27),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    onPressed: onPressed,
    icon: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon case final icon?) ...[
          Icon(icon, size: 13, color: launcherLink),
          const SizedBox(width: 6),
        ],
        Text(label, style: const TextStyle(fontSize: 12, color: launcherLink)),
      ],
    ),
  );
}

class LauncherStatusDot extends StatelessWidget {
  const LauncherStatusDot({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: active ? launcherGreen : const Color(0xff777777),
    ),
    child: const SizedBox.square(dimension: 7),
  );
}

class LauncherNavigationRow extends StatelessWidget {
  const LauncherNavigationRow({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.statusIndicator,
    this.selected = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Widget? leading;
  final Widget? statusIndicator;
  final bool selected, compact;

  @override
  Widget build(BuildContext context) => Semantics(
    label: compact ? label : null,
    selected: selected,
    button: true,
    child: LayoutBuilder(
      builder: (context, constraints) => MacosIconButton(
        backgroundColor: selected ? launcherBlue : const Color(0x00000000),
        borderRadius: BorderRadius.circular(4),
        boxConstraints: const BoxConstraints(minHeight: 27),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        onPressed: onPressed,
        icon: SizedBox(
          width: (constraints.maxWidth - 16).clamp(0, double.infinity),
          child: Row(
            mainAxisAlignment: compact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              if (leading case final leading?)
                leading
              else if (icon case final icon?)
                Icon(
                  icon,
                  size: 14,
                  color: selected ? const Color(0xffffffff) : launcherLink,
                ),
              if (!compact) ...[
                if (icon != null || leading != null) const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                ?statusIndicator,
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
