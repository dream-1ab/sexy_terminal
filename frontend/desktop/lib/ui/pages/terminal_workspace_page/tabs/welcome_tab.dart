import 'package:flutter/material.dart';
import 'package:macos_ui/macos_ui.dart';

import '../workspace_tab.dart';

class WelcomeTab extends WorkspaceTab {
  WelcomeTab({
    required this.onPressed,
    required this.onAddAgent,
    required this.onOpenResourceMonitor,
    required this.onOpenFileBrowser,
    required this.onBackToLauncher,
  });

  @override
  String get id => 'welcome';
  @override
  String get title => 'Welcome';
  @override
  IconData get icon => Icons.waving_hand_outlined;
  @override
  bool get closable => false;

  final VoidCallback onPressed;
  final VoidCallback onAddAgent;
  final VoidCallback onOpenResourceMonitor;
  final VoidCallback onOpenFileBrowser;
  final VoidCallback onBackToLauncher;

  @override
  Widget buildContent(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onPressed,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 16),
                  SizedBox(width: 6),
                  Text('New terminal'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onAddAgent,
              child: const Text('New coding agent'),
            ),
            const SizedBox(height: 12),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onOpenResourceMonitor,
              child: const Text('Resource monitor'),
            ),
            const SizedBox(height: 12),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onOpenFileBrowser,
              child: const Text('File browser'),
            ),
            const SizedBox(height: 12),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: onBackToLauncher,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.home_outlined, size: 16),
                  SizedBox(width: 6),
                  Text('Back to launcher'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
