import 'dart:io';

import 'package:dock_panel/dock_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:macos_ui/macos_ui.dart' show PushButton;
import 'package:provider/provider.dart';
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/generated/terminal.pb.dart' as rpc;
import 'package:sexy_terminal/ui/pages/terminal_workspace_page.dart';
import 'package:sexy_terminal/ui/pages/launcher_page.dart';
import 'package:sexy_terminal/ui/widgets/sectioned_dialog.dart';
import 'package:sexy_terminal/ui/widgets/app_context_menu.dart';
import 'package:sexy_terminal/ui/window_app_shell.dart';
import 'package:sexy_terminal/ui/window_navigator.dart';

void main() {
  testWidgets('switching dock tabs keeps opened pane state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: Scaffold(body: DockArea())),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DockArea)),
    );
    final manager = container.read(dockManagerProvider.notifier);
    manager.addPanel(
      DockPanel(id: 'first', title: 'First', builder: (_) => const TextField()),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'cached contents');
    final group = container.read(dockManagerProvider).root! as DockGroup;
    manager.addPanel(
      DockPanel(id: 'second', title: 'Second', builder: (_) => const Text('B')),
      targetGroupId: group.id,
    );
    await tester.pump();
    expect(find.byType(TextField), findsNothing);
    final hiddenField = find.byType(TextField, skipOffstage: false);
    expect(hiddenField, findsOneWidget);
    expect(Focus.of(tester.element(hiddenField)).hasFocus, isFalse);

    manager.setActiveIndex(group.id, 0);
    await tester.pump();
    expect(find.text('cached contents'), findsOneWidget);

    manager.removePanel('first');
    await tester.pump();
    expect(hiddenField, findsNothing);
  });

  testWidgets('maximizing a dock tab preserves both split panes', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: Scaffold(body: DockArea())),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DockArea)),
    );
    final manager = container.read(dockManagerProvider.notifier);
    const fileKey = ValueKey('file-browser-input');
    const otherKey = ValueKey('other-pane-input');
    manager.addPanel(
      DockPanel(
        id: 'files',
        title: 'Files',
        builder: (_) => const TextField(key: fileKey),
      ),
    );
    await tester.pump();
    final group = container.read(dockManagerProvider).root! as DockGroup;
    manager.addPanel(
      DockPanel(
        id: 'other',
        title: 'Other',
        builder: (_) => const TextField(key: otherKey),
      ),
    );
    manager.movePanel('other', group.id, DockPosition.right);
    await tester.pump();

    await tester.enterText(find.byKey(fileKey), '/projects/current');
    await tester.enterText(find.byKey(otherKey), 'other pane state');
    final restoredWidth = tester.getSize(find.byKey(fileKey)).width;

    manager.maximizePanel('files');
    await tester.pump();
    expect(find.text('/projects/current'), findsOneWidget);
    expect(find.byKey(otherKey), findsNothing);
    expect(
      tester.getSize(find.byKey(fileKey)).width,
      greaterThan(restoredWidth),
    );

    await tester.tap(find.byTooltip('Restore'));
    await tester.pump();
    expect(find.text('/projects/current'), findsOneWidget);
    expect(find.text('other pane state'), findsOneWidget);
    expect(tester.getSize(find.byKey(fileKey)).width, restoredWidth);
  });

  testWidgets('empty daemon workspace has docking and a new terminal action', (
    tester,
  ) async {
    final connection = DaemonConnection(
      const ConnectionProfile('Test', 'sexy_terminald'),
    );
    final appState = AppState();
    addTearDown(appState.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: ProviderScope(
          child: SexyTerminalApp(
            home: TerminalWorkspacePage(
              workspace: DaemonWorkspace(connection, 'Test', []),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(DockArea), findsOneWidget);
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('+ New terminal'), findsNothing);
    expect(find.byTooltip('New tab'), findsOneWidget);
    expect(find.text('New terminal'), findsOneWidget);
    expect(find.text('New coding agent'), findsOneWidget);
    await tester.tap(find.byTooltip('New tab'));
    await tester.pumpAndSettle();
    expect(find.text('Coding agent'), findsOneWidget);
    expect(find.text('Terminal'), findsOneWidget);
    Navigator.of(tester.element(find.text('Coding agent'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Resource monitor'), findsOneWidget);
    expect(find.text('File browser'), findsOneWidget);
  });

  testWidgets('workspace restores existing panel IDs and order', (
    tester,
  ) async {
    final connection = DaemonConnection(
      const ConnectionProfile('Test', 'sexy_terminald'),
    );
    final workspace = DaemonWorkspace(connection, 'Test', [
      rpc.SessionInfo(
        id: 'saved-terminal',
        session: rpc.SessionRef(workspace: 'Test', name: 'Saved terminal'),
      ),
    ]);
    final state = AppState();
    addTearDown(state.dispose);
    final layout = <String, dynamic>{
      'type': 'group',
      'id': 'saved-group',
      'panels': [
        'file-browser',
        'welcome',
        'session:saved-terminal',
        'resource-monitor',
      ],
      'activeIndex': 1,
    };
    state.saveDockLayout(workspace.id, layout);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: ProviderScope(
          child: SexyTerminalApp(
            home: TerminalWorkspacePage(workspace: workspace),
          ),
        ),
      ),
    );
    await tester.pump();
    final manager = ProviderScope.containerOf(
      tester.element(find.byType(DockArea)),
    ).read(dockManagerProvider.notifier);
    expect(manager.exportLayout(), layout);
  });

  testWidgets(
    'launcher shares dialog layout between settings and connections',
    (tester) async {
      final appState = AppState();
      addTearDown(appState.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: appState,
          child: SexyTerminalApp(home: LauncherPage(onOpenWorkspace: (_) {})),
        ),
      );

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SectionedDialog), findsOneWidget);
      await tester.tap(find.text('Launcher'));
      await tester.pumpAndSettle();
      expect(find.text('Show system overview'), findsOneWidget);
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add connection'));
      await tester.pumpAndSettle();
      expect(find.byType(SectionedDialog), findsOneWidget);
      await tester.tap(find.text('Daemon'));
      await tester.pumpAndSettle();
      expect(find.text('Daemon executable path (optional)'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'disabled connection stays offline and is labeled in the launcher',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);
      final group = ConnectionGroup(
        const ConnectionProfile('Test Local', 'sexy_terminald'),
        enabled: false,
      );
      state.connections.add(group);
      await state.refresh(group);
      expect(group.connection, isNull);
      expect(group.loading, isFalse);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: SexyTerminalApp(home: LauncherPage(onOpenWorkspace: (_) {})),
        ),
      );

      expect(find.text('Connection is disabled'), findsOneWidget);
      expect(find.text('+ New workspace'), findsNothing);
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Disabled'), findsOneWidget);

      await tester.tap(find.byType(ContextMenuButton));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('Connection details…')).maxLines, 1);
      expect(find.text('Delete connection…'), findsOneWidget);
      await tester.tap(find.text('Edit connection…'));
      await tester.pumpAndSettle();
      expect(find.byType(SectionedDialog), findsOneWidget);
      expect(find.text('Connection enabled'), findsNothing);
      await tester.tap(find.text('Daemon'));
      await tester.pumpAndSettle();
      for (final label in [
        'Install daemon',
        'Uninstall daemon…',
        'Refresh status',
      ]) {
        final button = find.ancestor(
          of: find.text(label),
          matching: find.byType(PushButton),
        );
        expect(tester.widget<PushButton>(button).onPressed, isNull);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('launcher sidebar toggle stays in the native header row', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: WindowHeaderInset(
          height: 32,
          child: SexyTerminalApp(home: LauncherPage(onOpenWorkspace: (_) {})),
        ),
      ),
    );

    final collapse = find.bySemanticsLabel('Collapse sidebar');
    expect(tester.getCenter(collapse).dy, lessThan(32));
    await tester.tap(collapse);
    await tester.pumpAndSettle();

    final expand = find.bySemanticsLabel('Expand sidebar');
    expect(tester.getCenter(expand).dy, lessThan(32));
    expect(
      tester.getCenter(expand).dx,
      Platform.isMacOS ? greaterThan(80) : lessThan(48),
    );
  });
}
