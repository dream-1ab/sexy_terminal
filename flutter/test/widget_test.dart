import 'package:dock_panel/dock_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/app_state.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/ui/pages/terminal_workspace_page.dart';
import 'package:sexy_terminal/window_app_shell.dart';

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
    expect(find.text('New terminal'), findsOneWidget);
    expect(find.text('Resource monitor'), findsOneWidget);
    expect(find.text('File browser'), findsOneWidget);
  });
}
