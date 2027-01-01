import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart' as app_provider;

import 'window_app_shell.dart';
import '../daemon/connection.dart';
import '../state/app_state.dart';
import 'window_navigator.dart';
import 'pages/launcher_page.dart';
import 'pages/terminal_workspace_page.dart';

WindowSpec launcherWindowSpec(AppState appState) => WindowSpec(
  id: 'launcher',
  title: 'Sexy terminal',
  size: const Size(980, 700),
  builder: (context) {
    final navigator = WindowNavigator.of(context);
    return app_provider.ChangeNotifierProvider.value(
      value: appState,
      child: SexyTerminalApp(
        onContextReady: (context) =>
            navigator.registerContext('launcher', context),
        home: LauncherPage(
          onOpenWorkspace: (workspace) {
            if (!appState.activatedWorkspaceIds.contains(workspace.id)) {
              appState.activatedWorkspaceIds.add(workspace.id);
            }
            navigator.open(workspaceWindowSpec(appState, workspace));
          },
        ),
      ),
    );
  },
);

WindowSpec workspaceWindowSpec(AppState appState, DaemonWorkspace workspace) {
  final id = 'workspace:${workspace.id}';
  return WindowSpec(
    id: id,
    title: '${workspace.connection.profile.label}/${workspace.name}',
    size: const Size(1200, 800),
    onClosed: () => appState.activatedWorkspaceIds.remove(workspace.id),
    builder: (context) {
      final navigator = WindowNavigator.of(context);
      return app_provider.ChangeNotifierProvider.value(
        value: appState,
        child: SexyTerminalApp(
          onContextReady: (context) => navigator.registerContext(id, context),
          home: ProviderScope(
            child: TerminalWorkspacePage(workspace: workspace),
          ),
        ),
      );
    },
  );
}

Future<void> requestApplicationQuit(
  BuildContext context,
  AppState appState,
) async {
  if (appState.activatedWorkspaceIds.isEmpty) {
    await appState.closeConnections();
    await ServicesBinding.instance.exitApplication(AppExitType.required);
    return;
  }
  final confirmed = await showMacosAlertDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) => MacosAlertDialog(
      appIcon: const Icon(Icons.terminal, size: 48),
      title: const Text('Quit Sexy terminal?'),
      message: Text(
        '${appState.activatedWorkspaceIds.length} workspace window(s) '
        'are still running.',
      ),
      secondaryButton: PushButton(
        controlSize: ControlSize.large,
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      primaryButton: PushButton(
        controlSize: ControlSize.large,
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Quit'),
      ),
    ),
  );
  if (confirmed == true) {
    await appState.closeConnections();
    await ServicesBinding.instance.exitApplication(AppExitType.required);
  }
}
