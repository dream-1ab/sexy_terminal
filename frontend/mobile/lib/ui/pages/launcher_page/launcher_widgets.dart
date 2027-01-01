import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/ui/pages/launcher_page/host_os_icon.dart';

class LauncherHeading extends StatelessWidget {
  const LauncherHeading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
  );
}

Future<bool> confirmLauncherAction(
  BuildContext context,
  String title,
  String message,
  String action, {
  bool destructive = false,
  bool enabled = true,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: enabled ? () => Navigator.pop(context, true) : null,
            style: destructive
                ? TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  )
                : null,
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Widget mobileHostIcon(ConnectionGroup group, {required double size}) {
  final os = group.lastDaemonStatus?.operatingSystem;
  return os == null || os.trim().isEmpty
      ? Icon(CupertinoIcons.cube_box, size: size)
      : SizedBox(
          width: size,
          child: Center(child: HostOsIcon(os, size: size)),
        );
}
