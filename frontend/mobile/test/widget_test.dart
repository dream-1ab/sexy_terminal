import 'package:flutter/material.dart'
    show
        ActionChip,
        BottomSheet,
        MaterialApp,
        NavigationBar,
        PageView,
        Slider,
        TabBar;
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:provider/provider.dart';
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/daemon_binaries.dart';
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;
import 'package:sexy_terminal/ui/pages/terminal_workspace_page/tabs/terminal/terminal_pane.dart';
import 'package:sexy_terminal_mobile/main.dart';
import 'package:sexy_terminal_mobile/ui/pages/terminal_workspace_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mobile reads the daemon manifest from the desktop package', () async {
    expect(await loadDaemonVersion(), matches(RegExp(r'^\d+\.\d+\.\d+$')));
  });

  testWidgets('mobile launcher opens the SSH connection form', (tester) async {
    final state = AppState(includeLocal: false);
    addTearDown(state.dispose);
    await tester.pumpWidget(
      SexyTerminalMobile(state: state, initialize: Future.value()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Workspaces'), findsWidgets);
    await tester.tap(find.text('Add SSH connection'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Direct configuration'));
    await tester.pumpAndSettle();
    expect(find.text('Trusted host fingerprint'), findsOneWidget);
    expect(find.text('SSH private key'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'Port forwarding'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add forward'));
    await tester.tap(find.text('Add forward'));
    await tester.pumpAndSettle();
    expect(find.text('Local −L'), findsOneWidget);
    expect(find.text('Listen port'), findsOneWidget);
    expect(find.text('Dest. port'), findsOneWidget);
    expect(find.text('Test connection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'connection tabs switch workspaces and terminal settings use the mobile range',
    (tester) async {
      final state = AppState(includeLocal: false);
      addTearDown(state.dispose);
      state.connections.addAll([
        ConnectionGroup(const ConnectionProfile('Local', 'sexy_terminald'))
          ..error = 'Local connection error',
        ConnectionGroup(const ConnectionProfile('GPU Server', 'sexy_terminald'))
          ..error = 'GPU connection error',
      ]);
      await tester.pumpWidget(
        SexyTerminalMobile(state: state, initialize: Future.value()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('Local connection error'), findsOneWidget);
      await tester.tap(find.text('GPU Server'));
      await tester.pumpAndSettle();
      expect(find.text('GPU connection error'), findsOneWidget);
      expect(find.text('Local connection error'), findsNothing);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.min, 6);
      expect(slider.max, 14);
      expect(slider.value, inInclusiveRange(6, 14));
    },
  );

  testWidgets(
    'launcher swipes and animates back to workspaces from a connection',
    (tester) async {
      final state = AppState(includeLocal: false);
      addTearDown(state.dispose);
      state.connections.add(
        ConnectionGroup(
          const ConnectionProfile('Test host', 'sexy_terminald'),
          enabled: false,
        ),
      );
      await tester.pumpWidget(
        SexyTerminalMobile(state: state, initialize: Future.value()),
      );
      await tester.pumpAndSettle();
      int selectedPage() => tester
          .widget<NavigationBar>(find.byType(NavigationBar))
          .selectedIndex;

      expect(selectedPage(), 1);
      await tester.fling(find.byType(PageView), const Offset(600, 0), 1500);
      await tester.pumpAndSettle();
      expect(selectedPage(), 0);

      await tester.tap(find.text('Test host'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final position = tester
          .widget<PageView>(find.byType(PageView))
          .controller!
          .page!;
      expect(position, greaterThan(0));
      expect(position, lessThan(1));
      await tester.pumpAndSettle();
      expect(selectedPage(), 1);

      await tester.fling(find.byType(PageView), const Offset(-600, 0), 1500);
      await tester.pumpAndSettle();
      expect(selectedPage(), 2);
    },
  );

  testWidgets('workspace row opens the workspace action sheet', (tester) async {
    final state = AppState(includeLocal: false);
    addTearDown(state.dispose);
    const profile = ConnectionProfile('GPU Server', 'sexy_terminald');
    final channel = ClientChannel('127.0.0.1');
    addTearDown(channel.terminate);
    state.connections.add(
      ConnectionGroup(profile)
        ..connection = _TestConnection(
          profile,
          rpc.TerminalDaemonClient(channel),
        )
        ..listing = rpc.SessionList(
          workspaces: ['Training'],
          sessions: [
            for (final (name, running) in [('Shell', true), ('Logs', false)])
              rpc.SessionInfo(
                session: rpc.SessionRef(workspace: 'Training', name: name),
                running: running,
              ),
          ],
        ),
    );
    await tester.pumpWidget(
      SexyTerminalMobile(state: state, initialize: Future.value()),
    );
    await tester.pumpAndSettle();

    expect(find.text('1/2 running'), findsOneWidget);
    await tester.tap(find.byTooltip('Workspace actions'));
    await tester.pumpAndSettle();
    for (final label in [
      'New terminal',
      'Rename workspace',
      'Duplicate workspace',
      'Start all sessions',
      'Stop all sessions',
      'Delete workspace',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Delete workspace'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Delete Training?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('restores a saved mobile terminal tab and its actions', (
    tester,
  ) async {
    final state = AppState(includeLocal: false);
    addTearDown(state.dispose);
    const profile = ConnectionProfile('GPU Server', 'sexy_terminald');
    final channel = ClientChannel('127.0.0.1');
    addTearDown(channel.terminate);
    final workspace = DaemonWorkspace(
      _TestConnection(profile, rpc.TerminalDaemonClient(channel)),
      'Training',
      [
        for (final name in ['Shell', 'Logs'])
          rpc.SessionInfo(
            id: name.toLowerCase(),
            session: rpc.SessionRef(workspace: 'Training', name: name),
          ),
      ],
    );
    final layoutKey = 'mobile:${workspace.id}';
    state.saveDockLayout(layoutKey, {
      'selected': 'session:logs',
      'tools': ['tool:monitor', 'tool:files'],
    });
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: TerminalWorkspacePage(workspace: workspace)),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<TerminalPane>(find.byType(TerminalPane)).session.name,
      'Logs',
    );
    expect(find.text('Monitor'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
    await tester.tap(find.byTooltip('Terminal actions'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Start terminal'),
      ),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shell'));
    await tester.pumpAndSettle();
    expect(state.dockLayout(layoutKey)?['selected'], 'session:shell');
  });
}

class _TestConnection extends DaemonConnection {
  _TestConnection(super.profile, this.client);

  @override
  final rpc.TerminalDaemonClient client;
}
