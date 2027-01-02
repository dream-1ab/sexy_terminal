import 'dart:async';

import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show Icons, Theme;
import 'package:gpt_markdown/gpt_markdown.dart'
    show GptMarkdown, GptMarkdownTheme;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:macos_ui/macos_ui.dart'
    show MacosTooltip, ProgressCircle, PushButton;
import 'package:provider/provider.dart';
import 'package:sexy_terminal/daemon/connection.dart';
import 'package:sexy_terminal/daemon/generated/acp.pbgrpc.dart' as acp;
import 'package:sexy_terminal/state/app_state.dart';
import 'package:sexy_terminal/ui/pages/terminal_workspace_page.dart';
import 'package:sexy_terminal/ui/window_app_shell.dart';

void main() {
  testWidgets(
    'desktop agent tab runs a conversation and removes it over gRPC',
    (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const accent = MethodChannel('appkit_ui_element_colors');
      messenger.setMockMethodCallHandler(
        accent,
        (_) async => {'hueComponent': 0.5},
      );
      addTearDown(() => messenger.setMockMethodCallHandler(accent, null));
      final fixture = _AgentFixture();
      final server = Server.create(services: [fixture]);
      await tester.runAsync(() => server.serve(address: '127.0.0.1', port: 0));
      final channel = ClientChannel(
        '127.0.0.1',
        port: server.port!,
        options: const ChannelOptions(
          credentials: ChannelCredentials.insecure(),
        ),
      );
      final connection = _Connection(acp.AgentConversationsClient(channel));
      final appState = AppState();
      addTearDown(() async {
        appState.dispose();
        unawaited(fixture._updates.close());
        unawaited(channel.terminate());
        unawaited(server.shutdown());
      });

      Future<void> waitFor(Finder finder) async {
        for (var attempt = 0; attempt < 100; attempt++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 50));
          if (finder.evaluate().isNotEmpty) return;
        }
        expect(finder, findsOneWidget);
      }

      Future<void> openWorkspace() => tester.pumpWidget(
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
      await openWorkspace();
      await waitFor(find.text('New coding agent'));
      await tester.tap(find.text('New coding agent'));
      await waitFor(find.text('New session'));
      final newSession = tester.widget<Text>(find.text('New session'));
      expect(newSession.style?.color, const Color(0xffb8c0cc));
      expect(newSession.style?.fontSize, 12);
      expect(find.text('Install the fixture adapter.'), findsNothing);
      await tester.tap(find.text('Install'));
      await tester.pump();
      expect(find.text('Install the fixture adapter.'), findsOneWidget);
      await tester.tap(find.text('New session'));
      await waitFor(find.text('Start session'));
      expect(find.text('Working directory on the daemon host'), findsOneWidget);
      expect(
        find.text('Leave blank to use the daemon user’s home directory.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Start session'));
      await waitFor(find.text('Model A'));
      await waitFor(find.text('My saved prompt'));
      expect(find.text('You'), findsOneWidget);
      expect(fixture.created?.hasHome(), isTrue);
      expect(fixture.saved?.workspace, 'Test');
      expect(fixture.saved?.sessionId, 'created-session');
      final firstTabId = fixture.saved!.id;
      expect(firstTabId, isNotEmpty);
      expect(find.text('250 / 1000 tokens (25%)'), findsOneWidget);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(420, 600));
      await tester.pump();
      Finder macosTooltip(String message) => find.byWidgetPredicate(
        (widget) => widget is MacosTooltip && widget.message == message,
      );
      final sendBounds = tester.getRect(macosTooltip('Send'));
      final modelBounds = tester.getRect(macosTooltip('Model'));
      final inputBounds = tester.getRect(find.byType(EditableText));
      expect(sendBounds.right, closeTo(inputBounds.right + 3, 0.5));
      expect(sendBounds.left - modelBounds.right, closeTo(6, 0.5));
      final modelTextWidth = tester.getSize(find.text('Model A')).width;
      expect(modelBounds.width, closeTo(modelTextWidth + 36, 0.5));
      await tester.tap(macosTooltip('Model'));
      await waitFor(find.text('Model B'));
      await tester.tap(find.text('Model B'));
      await waitFor(find.text('Model B'));
      expect(fixture.config?.selectValue, 'b');
      await waitFor(find.text('More options'));
      expect(find.widgetWithText(PushButton, 'Mode'), findsNothing);
      await tester.tap(find.text('More options'));
      await waitFor(find.text('Session options'));
      await waitFor(find.text('Build mode'));
      await tester.tap(find.text('Build mode'));
      await waitFor(find.text('Plan mode'));
      await tester.tap(find.text('Plan mode'));
      await waitFor(find.text('Plan mode'));
      expect(fixture.mode?.modeId, 'plan');
      await tester.tap(find.text('Close'));
      fixture._updates.add(
        acp.ConversationUpdate(
          agentUpdateJson: '{"sessionUpdate":"plan","entries":[{"content":"Inspect files","status":"in_progress","priority":"high"}]}',
        ),
      );
      await waitFor(find.text('Plan · 0/1'));
      expect(find.text('Inspect files'), findsOneWidget);
      fixture._updates.add(
        acp.ConversationUpdate(
          agentUpdateJson: '{"sessionUpdate":"plan","entries":[{"content":"Inspect files","status":"completed","priority":"high"},{"content":"Review changes","status":"pending","priority":"medium"}]}',
        ),
      );
      await waitFor(find.text('Plan · 1/2'));
      expect(find.text('Review changes'), findsOneWidget);
      await waitFor(find.text('Message the agent'));
      final input = find.byType(EditableText);
      await tester.enterText(input, '/');
      await waitFor(find.text('/status'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(tester.widget<EditableText>(input).controller.text, '/status ');
      expect(fixture.prompt, isNull);
      await tester.enterText(input, '/he');
      await waitFor(find.text('/help'));
      expect(find.text('/status'), findsNothing);
      await tester.tap(find.text('/help'));
      await tester.pump();
      expect(tester.widget<EditableText>(input).controller.text, '/help ');
      await tester.tap(macosTooltip('Composer actions'));
      await waitFor(find.text('Commands'));
      await tester.tap(find.text('Commands'));
      await waitFor(find.text('/status'));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('/status'), findsNothing);
      await tester.binding.setSurfaceSize(null);
      await tester.pump();
      expect(
        tester.getRect(macosTooltip('Send')).right,
        closeTo(tester.getRect(input).right + 3, 0.5),
      );
      await tester.enterText(input, 'Draft');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(tester.widget<EditableText>(input).controller.text, 'Draft\n');
      expect(fixture.prompt, isNull);
      await tester.enterText(input, 'Hello');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await waitFor(
        find.byWidgetPredicate(
          (widget) =>
              widget is PushButton &&
              widget.onPressed != null &&
              widget.child is Text &&
              (widget.child as Text).data == 'Allow once',
        ),
      );
      expect(fixture.prompt?.text, 'Hello');
      expect(find.text('Hello'), findsOneWidget);
      final composerBottom = tester.getRect(macosTooltip('Send')).bottom;
      fixture._updates.add(
        acp.ConversationUpdate(
          elicitation: acp.Elicitation(
            id: 'install-scope',
            message: 'Choose the install scope',
            schemaJson: '{"type":"object","properties":{"scope":{"type":"string","title":"Choose the install scope","oneOf":[{"const":"cli","title":"CLI only"},{"const":"all","title":"CLI and configuration"}]},"note":{"type":"string","title":"Optional note"}},"required":["scope"]}',
          ),
        ),
      );
      await waitFor(find.text('CLI only'));
      expect(tester.getRect(macosTooltip('Send')).bottom, composerBottom);
      expect(find.text('Choose the install scope'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Icon &&
              widget.icon == Icons.radio_button_unchecked &&
              widget.semanticLabel == null,
        ),
        findsNWidgets(2),
      );
      await tester.ensureVisible(find.text('CLI only'));
      await tester.tap(find.text('CLI only'));
      await tester.pump();
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
      await tester.ensureVisible(find.text('Submit'));
      await tester.tap(find.text('Submit'));
      await waitFor(find.text('Allow once'));
      expect(fixture.elicitationAnswer?.contentJson, '{"scope":"cli"}');
      expect(find.text('Choose the install scope'), findsNothing);
      await tester.ensureVisible(find.text('Allow once'));
      await tester.pump();
      await tester.tap(find.text('Allow once'));
      await waitFor(find.text('Agent response', findRichText: true));
      final markdown = find.byWidgetPredicate(
        (widget) =>
            widget is GptMarkdown && widget.data.contains('Agent response'),
      );
      final markdownContext = tester.element(markdown);
      expect(Theme.of(markdownContext).brightness, Brightness.dark);
      expect(
        GptMarkdownTheme.of(markdownContext).h1?.color,
        const Color(0xfff1f1f1),
      );
      expect(
        tester
            .widget<GptMarkdown>(markdown)
            .styleSheet
            ?.table
            ?.headerBackground,
        const Color(0xff2b2b2b),
      );
      expect(
        tester
            .widget<GptMarkdown>(markdown)
            .styleSheet
            ?.codeBlock
            ?.backgroundColor,
        const Color(0xff1e1e1e),
      );

      await waitFor(
        find.text('3.14 sec    Total action time: 2400 ms    1 tool call'),
      );
      expect(find.text('Read file · lib/main.dart'), findsNothing);
      await tester.tap(find.text('Called tools'));
      await tester.pumpAndSettle();
      expect(find.text('Read file · lib/main.dart'), findsOneWidget);
      expect(find.text('2400 ms'), findsOneWidget);
      expect(find.text('Completed (exit 0)'), findsOneWidget);
      await tester.tap(find.text('Read file · lib/main.dart'));
      await tester.pumpAndSettle();
      expect(find.textContaining('command output'), findsOneWidget);
      expect(find.textContaining('tool result'), findsOneWidget);
      expect(find.textContaining('Exit code: 0'), findsOneWidget);
      expect(find.text('Read file · in progress'), findsNothing);
      expect(find.text('Think'), findsOneWidget);
      expect(
        find.text('Inspecting the directory', findRichText: true),
        findsNothing,
      );
      await tester.tap(find.text('Think'));
      await tester.pumpAndSettle();
      expect(
        find.text('Inspecting the directory', findRichText: true),
        findsOneWidget,
      );
      expect(fixture.answer?.optionId, 'allow');
      final enabledMenu = find.byWidgetPredicate(
        (widget) =>
            widget is IgnorePointer &&
            !widget.ignoring &&
            widget.child is MacosTooltip &&
            (widget.child as MacosTooltip).message == 'Manage Agent history',
      );
      await tester.tap(macosTooltip('Back to sessions'));
      await waitFor(enabledMenu);
      expect(fixture.removed?.id, firstTabId);
      expect(find.text('Saved sessions'), findsNothing);

      final history = find.text('Agent history');
      final position = tester.getTopLeft(history);
      final refresh = fixture.refreshGate = Completer<void>();
      final refreshButton = macosTooltip('Refresh agents and sessions');
      final refreshBounds = tester.getRect(refreshButton);
      await tester.tap(refreshButton);
      await waitFor(find.byType(ProgressCircle));
      expect(tester.getTopLeft(history), position);
      expect(tester.getRect(refreshButton), refreshBounds);
      expect(enabledMenu, findsWidgets);
      refresh.complete();

      final status = find.text('Stopped · 0 UIs');
      expect(tester.widget<Text>(status).style?.fontSize, 12);
      await tester.tap(status);
      await waitFor(find.text('Start session'));
      expect(fixture.attached?.sessionId, 'history');
      await tester.tap(macosTooltip('Back to sessions'));
      await waitFor(enabledMenu);

      Future<void> requestFork() async {
        await waitFor(enabledMenu);
        await tester.tap(macosTooltip('Manage Agent history'));
        await tester.pump();
        await tester.tap(find.text('Fork session'));
      }

      await requestFork();
      await waitFor(find.text('Agent does not support forking'));
      fixture.forkSupported = true;
      await requestFork();
      await waitFor(find.text('Agent history · Fork'));
      await waitFor(find.text('Start session'));
      expect(fixture.forkSource?.sessionId, 'history');
      expect(fixture.attached?.sessionId, 'fork');
      expect(fixture.forkStarts, 0);

      await tester.tap(find.byTooltip('New tab'));
      await waitFor(find.text('Coding agent'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Coding agent'));
      await waitFor(find.text('Agent history'));
      expect(find.text('Coding Agents'), findsNWidgets(2));
      await tester.tap(find.text('Agent history'));
      await waitFor(find.text('Start session'));
      expect(fixture.saved?.sessionId, 'history');
      final secondTabId = fixture.saved!.id;
      expect(secondTabId, isNot(firstTabId));
      expect(fixture.entries[firstTabId]?.sessionId, 'fork');
      expect(fixture.entries[secondTabId]?.sessionId, 'history');

      await tester.tap(find.text('Coding Agents').first);
      await waitFor(find.text('Agent history · Fork'));
      expect(fixture.entries, hasLength(2));

      await tester.pumpWidget(const SizedBox.shrink());
      await openWorkspace();
      await waitFor(find.text('Agent history · Fork'));
      expect(find.text('Coding Agents'), findsNWidgets(2));
      await tester.tap(find.text('Coding Agents').last);
      await waitFor(find.text('Start session'));

      final header = find
          .ancestor(
            of: find.text('Coding Agents').last,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Row && widget.mainAxisSize == MainAxisSize.min,
            ),
          )
          .first;
      await tester.tap(
        find.descendant(of: header, matching: find.byIcon(Icons.close)),
      );
      await waitFor(find.text('Agent history · Fork'));
      expect(find.text('Coding Agents'), findsOneWidget);
      expect(fixture.removed?.id, secondTabId);
      expect(fixture.entries.keys, [firstTabId]);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

class _Connection extends DaemonConnection {
  _Connection(this._agents) : super(const ConnectionProfile('Test', ''));

  final acp.AgentConversationsClient _agents;

  @override
  acp.AgentConversationsClient get agents => _agents;
}

class _AgentFixture extends acp.AgentConversationsServiceBase {
  acp.CreateConversationRequest? created;
  acp.SetWorkspaceAgentRequest? saved;
  final entries = <String, acp.WorkspaceAgent>{};
  acp.AgentSessionRef? forkSource;
  acp.AgentSessionRef? attached;
  bool forkSupported = false;
  Completer<void>? refreshGate;
  int forkStarts = 0;
  acp.SendPromptRequest? prompt;
  acp.SetSessionConfigOptionRequest? config;
  acp.AnswerElicitationRequest? elicitationAnswer;
  acp.SetSessionModeRequest? mode;

  acp.SessionMetadata _metadata(String model) => acp.SessionMetadata(
    sessionModesJson:
        '{"currentModeId":"${mode?.modeId ?? "build"}","availableModes":[{"id":"build","name":"Build mode"},{"id":"plan","name":"Plan mode"}]}',
    configOptionsJson:
        '[{"id":"model","name":"Model","category":"model","type":"select","currentValue":"$model","options":[{"value":"a","name":"Model A"},{"value":"b","name":"Model B"}]}]',
    availableCommandsJson:
        '[{"name":"help","description":"${List.filled(80, 'Long description').join(' ')}"},'
        '{"name":"status","description":"Current status","input":{"hint":"optional scope"}}]',
    usageJson: '{"used":250,"size":1000}',
  );
  acp.AnswerPermissionRequest? answer;
  acp.WorkspaceAgentRef? removed;
  final _updates = StreamController<acp.ConversationUpdate>.broadcast();
  final _conversation = acp.Conversation(
    id: 'conversation',
    agentId: 'fixture',
    agentSessionId: 'created-session',
    workingDirectory: '/home/test',
    state: acp.ConversationState.IDLE,
  );

  @override
  Future<acp.Accepted> setSessionMode(
    ServiceCall call,
    acp.SetSessionModeRequest request,
  ) async {
    mode = request;
    _updates.add(acp.ConversationUpdate(metadata: _metadata("b")));
    return acp.Accepted();
  }

  @override
  Future<acp.ListWorkspaceAgentsResponse> listWorkspaceAgents(
    ServiceCall call,
    acp.ListWorkspaceAgentsRequest request,
  ) async => acp.ListWorkspaceAgentsResponse(agents: entries.values);

  @override
  Future<acp.ListAgentSessionsResponse> listAgentSessions(
    ServiceCall call,
    acp.ListAgentSessionsRequest request,
  ) async {
    await refreshGate?.future;
    return acp.ListAgentSessionsResponse(
      sessions: [
        if (forkSource != null && forkSupported)
          acp.AgentSessionInfo(
            title: 'Agent history · Fork',
            session: acp.AgentSessionRef(
              agentId: 'fixture',
              sessionId: 'fork',
              workingDirectory: '/home/test',
            ),
          ),
        acp.AgentSessionInfo(
          title: 'Agent history',
          session: acp.AgentSessionRef(
            agentId: 'fixture',
            sessionId: 'history',
            workingDirectory: '/home/test',
          ),
        ),
      ],
    );
  }

  @override
  Future<acp.ForkAgentSessionResponse> forkAgentSession(
    ServiceCall call,
    acp.AgentSessionRef request,
  ) async {
    forkSource = request;
    if (!forkSupported) {
      return acp.ForkAgentSessionResponse(
        unsupportedReason: 'Agent does not support forking',
      );
    }
    return acp.ForkAgentSessionResponse(
      session: acp.AgentSessionRef(
        agentId: request.agentId,
        sessionId: 'fork',
        workingDirectory: request.workingDirectory,
      ),
    );
  }

  @override
  Future<acp.Conversation> attachAgentSession(
    ServiceCall call,
    acp.AgentSessionRef request,
  ) async {
    attached = request;
    return _forkConversation;
  }

  @override
  Future<acp.Conversation> startAgentSession(
    ServiceCall call,
    acp.AgentSessionRef request,
  ) async {
    forkStarts++;
    return _forkConversation;
  }

  final _forkConversation = acp.Conversation(
    id: 'fork-view',
    agentSessionId: 'fork',
    agentId: 'fixture',
    workingDirectory: '/home/test',
    state: acp.ConversationState.STOPPED,
  );

  @override
  Future<acp.ListAgentsResponse> listAgents(
    ServiceCall call,
    acp.ListAgentsRequest request,
  ) async => acp.ListAgentsResponse(
    agents: [
      acp.Agent(
        id: 'fixture',
        name: 'Fixture',
        availability: acp.Availability.READY,
      ),
      acp.Agent(
        id: 'missing',
        name: 'Missing agent',
        availability: acp.Availability.MISSING,
        installInstructions: ['Install the fixture adapter.'],
      ),
    ],
  );

  @override
  Future<acp.Conversation> createConversation(
    ServiceCall call,
    acp.CreateConversationRequest request,
  ) async {
    created = request;
    return _conversation;
  }

  @override
  Future<acp.WorkspaceAgent> setWorkspaceAgent(
    ServiceCall call,
    acp.SetWorkspaceAgentRequest request,
  ) async {
    saved = request;
    return entries[request.id] = acp.WorkspaceAgent(
      id: request.hasId() ? request.id : 'entry',
      agentId: request.agentId,
      sessionId: request.sessionId,
    );
  }

  @override
  Future<acp.Accepted> removeWorkspaceAgent(
    ServiceCall call,
    acp.WorkspaceAgentRef request,
  ) async {
    removed = request;
    entries.remove(request.id);
    return acp.Accepted();
  }

  @override
  Stream<acp.ConversationUpdate> watchConversation(
    ServiceCall call,
    acp.ConversationRef request,
  ) async* {
    yield acp.ConversationUpdate(
      snapshot: acp.ConversationSnapshot(
        conversation: request.conversationId == 'fork-view'
            ? _forkConversation
            : _conversation,
        metadata: _metadata("a"),
      ),
    );
    if (request.conversationId == _conversation.id) {
      yield acp.ConversationUpdate(resetReplay: true);
      yield acp.ConversationUpdate(
        agentUpdateJson: '{"sessionUpdate":"user_message_chunk","content":{"type":"text","text":"My saved "}}',
      );
      yield acp.ConversationUpdate(
        agentUpdateJson: '{"sessionUpdate":"user_message_chunk","content":{"type":"text","text":"prompt"}}',
      );
      yield acp.ConversationUpdate(
        agentUpdateJson: '{"sessionUpdate":"agent_message_chunk","content":{"type":"text","text":"Saved reply"}}',
      );
    }
    yield* _updates.stream;
  }

  @override
  Future<acp.Accepted> setSessionConfigOption(
    ServiceCall call,
    acp.SetSessionConfigOptionRequest request,
  ) async {
    config = request;
    _updates.add(
      acp.ConversationUpdate(metadata: _metadata(request.selectValue)),
    );
    return acp.Accepted();
  }

  @override
  Future<acp.Accepted> sendPrompt(
    ServiceCall call,
    acp.SendPromptRequest request,
  ) async {
    prompt = request;
    _updates.add(
      acp.ConversationUpdate(prompt: acp.SubmittedPrompt(text: request.text)),
    );
    _updates.add(
      acp.ConversationUpdate(
        agentUpdateJson: '{"sessionUpdate":"user_message_chunk","content":{"type":"text","text":"Hello"}}',
      ),
    );
    _updates.add(
      acp.ConversationUpdate(
        permission: acp.Permission(
          id: 'permission',
          toolCallJson: '{}',
          options: [acp.PermissionOption(id: 'allow', label: 'Allow once')],
        ),
      ),
    );
    return acp.Accepted();
  }

  @override
  Future<acp.Accepted> answerElicitation(
    ServiceCall call,
    acp.AnswerElicitationRequest request,
  ) async {
    elicitationAnswer = request;
    _updates.add(
      acp.ConversationUpdate(elicitationResolved: request.elicitationId),
    );
    return acp.Accepted();
  }

  @override
  Future<acp.Accepted> answerPermission(
    ServiceCall call,
    acp.AnswerPermissionRequest request,
  ) async {
    answer = request;
    _updates
      ..add(acp.ConversationUpdate(permissionResolved: request.permissionId))
      ..add(
        acp.ConversationUpdate(
          agentUpdateJson: '{"sessionUpdate":"agent_thought_chunk","content":{"text":"Inspecting the directory"}}',
        ),
      )
      ..add(
        acp.ConversationUpdate(
          agentUpdateJson: '{"sessionUpdate":"tool_call","toolCallId":"read","title":"Read file","rawInput":{"path":"lib/main.dart"},"status":"in_progress"}',
        ),
      )
      ..add(
        acp.ConversationUpdate(
          agentUpdateJson: '{"sessionUpdate":"tool_call_update","toolCallId":"read","status":"completed","sexyTerminalElapsedMs":2400,"content":[{"type":"content","content":{"type":"text","text":"tool result"}}],"rawOutput":{"stdout":"command output","stderr":"warning","exitCode":0}}',
        ),
      )
      ..add(
        acp.ConversationUpdate(
          agentUpdateJson: '{"sessionUpdate":"agent_message_chunk","content":{"text":"**Agent response**"}}',
        ),
      )
      ..add(
        acp.ConversationUpdate(
          turnFinished: acp.TurnFinished(stopReason: 'end_turn')
            ..elapsedMs = Int64(3140),
        ),
      );
    return acp.Accepted();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
