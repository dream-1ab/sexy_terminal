import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';

import '../../../state/app_state.dart';
import '../../widgets/launcher_controls.dart';
import 'connection_status_dot.dart';
import 'host_os_icon.dart';

class ConnectionSidebar extends StatelessWidget {
  const ConnectionSidebar({
    super.key,
    required this.connections,
    required this.selected,
    required this.collapsed,
    required this.headerHeight,
    required this.inlineToggle,
    required this.onSelect,
    required this.onAdd,
    required this.onSettings,
  });

  final List<ConnectionGroup> connections;
  final ConnectionGroup? selected;
  final bool collapsed;
  final double headerHeight;
  final Widget? inlineToggle;
  final ValueChanged<ConnectionGroup> onSelect;
  final VoidCallback onAdd;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    return ColoredBox(
      color: launcherSidebar,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (inlineToggle == null)
              SizedBox(height: (headerHeight - 8).clamp(0, double.infinity))
            else
              Align(alignment: Alignment.centerRight, child: inlineToggle),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 0, 16),
              child: Row(
                children: [
                  Image.asset(
                    'assets/app_icon_reference.png',
                    width: 24,
                    height: 24,
                  ),
                  if (!collapsed) ...[
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text(
                        'Sexy Terminal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xffef4395),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!collapsed)
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 0, 6),
                child: Text(
                  'CONNECTIONS',
                  style: theme.typography.caption2.copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                children: [
                  for (final item in connections)
                    LauncherNavigationRow(
                      label: item.profile.label,
                      icon: item.profile.remote
                          ? CupertinoIcons.cube
                          : CupertinoIcons.device_laptop,
                      leading: switch (item.lastDaemonStatus?.operatingSystem) {
                        final os? when os.trim().isNotEmpty => SizedBox(
                          width: 14,
                          child: Center(
                            child: HostOsIcon(
                              os,
                              size: 14,
                              color: item == selected
                                  ? const Color(0xffffffff)
                                  : launcherLink,
                            ),
                          ),
                        ),
                        _ => null,
                      },
                      selected: item == selected,
                      compact: collapsed,
                      statusIndicator: ConnectionStatusDot(status: item.status),
                      onPressed: () => onSelect(item),
                    ),
                  if (collapsed)
                    LauncherNavigationRow(
                      label: 'Add connection',
                      compact: true,
                      icon: CupertinoIcons.plus,
                      onPressed: onAdd,
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: LauncherLink(
                        'Add connection',
                        icon: CupertinoIcons.plus,
                        onPressed: onAdd,
                      ),
                    ),
                ],
              ),
            ),
            const ColoredBox(color: launcherBorder, child: SizedBox(height: 1)),
            const SizedBox(height: 6),
            LauncherNavigationRow(
              label: 'Settings',
              compact: collapsed,
              icon: CupertinoIcons.slider_horizontal_3,
              onPressed: onSettings,
            ),
          ],
        ),
      ),
    );
  }
}
