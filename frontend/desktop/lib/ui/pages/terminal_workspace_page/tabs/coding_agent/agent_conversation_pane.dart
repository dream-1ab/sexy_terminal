part of 'coding_agent_tab.dart';

class _AgentConversationPane extends StatefulWidget {
  const _AgentConversationPane({super.key, required this.tab});

  final _AgentChatSession tab;

  @override
  State<_AgentConversationPane> createState() => _AgentConversationPaneState();
}

class _AgentConversationPaneState extends State<_AgentConversationPane> {
  final _prompt = TextEditingController();
  final _promptFocus = FocusNode();
  final _scroll = ScrollController();
  final _commandScroll = ScrollController();
  static const _commandRowHeight = 62.0;
  static final _slashPrefix = RegExp(r'^/[^\s/]*$');
  bool _showCommands = false;
  bool _showActions = false;
  String? _settingsGroup;
  List<Map<String, dynamic>> _plan = const [];
  bool _planExpanded = true;
  int _commandIndex = 0;

  List<Map<String, dynamic>> get _matchingCommands {
    final query = _slashPrefix.hasMatch(_prompt.text)
        ? _prompt.text.substring(1).toLowerCase()
        : '';
    return _AgentSessionOptions._commands(_metadata)
        .where(
          (command) =>
              (command['name'] as String).toLowerCase().contains(query),
        )
        .toList();
  }

  void _onPromptChanged(String value) {
    setState(() {
      _showCommands = _slashPrefix.hasMatch(value);
      _showActions = false;
      _settingsGroup = null;
      _commandIndex = 0;
    });
    if (_commandScroll.hasClients) _commandScroll.jumpTo(0);
  }

  void _moveCommand(int delta, int count) {
    if (count == 0) return;
    setState(() => _commandIndex = (_commandIndex + delta).clamp(0, count - 1));
    if (!_commandScroll.hasClients) return;
    final position = _commandScroll.position;
    final start = _commandIndex * _commandRowHeight;
    final end = start + _commandRowHeight;
    final target = start < position.pixels
        ? start
        : end > position.pixels + position.viewportDimension
        ? end - position.viewportDimension
        : position.pixels;
    _commandScroll.jumpTo(target.clamp(0.0, position.maxScrollExtent));
  }

  void _closePickers() => setState(() {
    _showCommands = false;
    _showActions = false;
    _settingsGroup = null;
  });

  Widget _commandList(List<Map<String, dynamic>> commands, int selected) {
    if (commands.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text('No matching commands'),
      );
    }
    return ListView.builder(
      controller: _commandScroll,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      shrinkWrap: true,
      itemCount: commands.length,
      itemExtent: _commandRowHeight,
      itemBuilder: (context, index) {
        final command = commands[index];
        final name = command['name'] as String;
        return _AgentPickerRow(
          selected: index == selected,
          onPressed: () => _insertCommand(name),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 12, height: 1.2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('/$name', maxLines: 1, overflow: TextOverflow.ellipsis),
                if (command['description'] case final String description
                    when description.isNotEmpty)
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _agentMuted),
                  ),
                if (command['input'] case {'hint': final String hint}
                    when hint.isNotEmpty)
                  Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _agentMuted),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  final _transcript = <({String label, String text})>[];
  final _turnReplies = <int, String>{};
  final _tools =
      <
        String,
        ({
          int index,
          String title,
          String status,
          String detail,
          int? elapsedMs,
          int? exitCode,
        })
      >{};
  final _commandRows = <int>{};
  final _toolOutputs = <int, ({String content, String raw})>{};
  bool _following = true;
  final _permissions = <String, rpc.Permission>{};
  final _elicitations = <String, rpc.Elicitation>{};
  StreamSubscription<rpc.ConversationUpdate>? _updates;
  rpc.Conversation? _conversation;
  rpc.SessionMetadata? _metadata;
  bool _historyTruncated = false;
  bool _turnHasRecordedPrompt = false;
  bool _busy = false;
  bool _attached = false;
  bool _steer = false;
  String? _error;

  _AgentChatSession get _tab => widget.tab;
  rpc.AgentConversationsClient get _client => _tab.client;
  bool get _ended => switch (_conversation?.state) {
    rpc.ConversationState.CLOSED ||
    rpc.ConversationState.FAILED ||
    rpc.ConversationState.STOPPED ||
    rpc.ConversationState.STARTING => true,
    _ => false,
  };
  bool get _running => _conversation?.state == rpc.ConversationState.RUNNING;
  bool get _canSteer => _running && _conversation!.steering;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackScroll);
    _conversation = _tab.conversation;
    _watch(_tab.conversation.id);
  }

  void _watch(String id) {
    _attached = true;
    _updates = _client
        .watchConversation(rpc.ConversationRef(conversationId: id))
        .listen(
          _applyUpdate,
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _attached = false;
              if (error is GrpcError && error.code == StatusCode.notFound) {
                _conversation = null;
                _metadata = null;
                _permissions.clear();
                _elicitations.clear();
              } else {
                _error = '$error';
              }
            });
          },
          onDone: () {
            if (mounted) setState(() => _attached = false);
          },
          cancelOnError: true,
        );
  }

  void _applyUpdate(rpc.ConversationUpdate update) {
    final follow = _following;
    setState(() {
      switch (update.whichUpdate()) {
        case rpc.ConversationUpdate_Update.snapshot:
          final snapshot = update.snapshot;
          _conversation = snapshot.conversation;
          _metadata = snapshot.hasMetadata() ? snapshot.metadata : null;
          _historyTruncated = snapshot.historyTruncated;
          _plan = const [];
          _turnHasRecordedPrompt = false;
          _transcript.clear();
          _turnReplies.clear();
          _tools.clear();
          _commandRows.clear();
          _toolOutputs.clear();
          _elicitations
            ..clear()
            ..addEntries(
              snapshot.elicitations.map((form) => MapEntry(form.id, form)),
            );
          _permissions
            ..clear()
            ..addEntries(
              snapshot.permissions.map((value) => MapEntry(value.id, value)),
            );
        case rpc.ConversationUpdate_Update.conversation:
          _conversation = update.conversation;
        case rpc.ConversationUpdate_Update.metadata:
          _metadata = update.metadata;
        case rpc.ConversationUpdate_Update.agentUpdateJson:
          _appendAgentUpdate(update.agentUpdateJson);
        case rpc.ConversationUpdate_Update.elicitation:
          _elicitations[update.elicitation.id] = update.elicitation;
        case rpc.ConversationUpdate_Update.elicitationResolved:
          _elicitations.remove(update.elicitationResolved);
        case rpc.ConversationUpdate_Update.permission:
          _permissions[update.permission.id] = update.permission;
        case rpc.ConversationUpdate_Update.permissionResolved:
          _permissions.remove(update.permissionResolved);
        case rpc.ConversationUpdate_Update.prompt:
          _turnHasRecordedPrompt = true;
          _transcript.add((
            label: update.prompt.steered ? 'You · steering' : 'You',
            text: update.prompt.text,
          ));
        case rpc.ConversationUpdate_Update.turnFinished:
          _turnHasRecordedPrompt = false;
          final turn = update.turnFinished;
          _appendActionSummary(
            turn.hasElapsedMs() ? turn.elapsedMs.toInt() : null,
          );
          if (turn.error.isNotEmpty || turn.stopReason != 'end_turn') {
            _transcript.add((
              label: 'Turn ended',
              text: turn.error.isEmpty ? turn.stopReason : turn.error,
            ));
          }
        case rpc.ConversationUpdate_Update.resetReplay:
          _plan = const [];
          _turnHasRecordedPrompt = false;
          _transcript.clear();
          _turnReplies.clear();
          _tools.clear();
          _commandRows.clear();
          _toolOutputs.clear();
        case rpc.ConversationUpdate_Update.notSet:
          break;
      }
    });
    if (follow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _following) _jumpToLatest();
      });
    }
  }

  void _appendActionSummary(int? elapsedMs) {
    final first = _transcript.lastIndexWhere(
      (item) => item.label == 'You' || item.label == 'Action summary',
    );
    final activity = _tools.values.where((tool) => tool.index > first).toList();
    final replies = _transcript
        .skip(first + 1)
        .where((item) => item.label == 'Agent')
        .map((item) => item.text)
        .join('\n\n');
    if (activity.isEmpty && replies.isEmpty && elapsedMs == null) return;
    if (replies.isNotEmpty) _turnReplies[_transcript.length] = replies;
    final commands = activity
        .where((tool) => _commandRows.contains(tool.index))
        .length;
    final tools = activity.length - commands;
    final timed = activity.where((tool) => tool.elapsedMs != null).toList();
    final totalMs = timed.fold<int>(
      0,
      (total, tool) => total + tool.elapsedMs!,
    );
    _transcript.add((
      label: 'Action summary',
      text: [
        if (elapsedMs != null) '${(elapsedMs / 1000).toStringAsFixed(2)} sec',
        if (timed.isNotEmpty)
          '${timed.length == activity.length ? 'Total action time' : 'Measured action time'}: $totalMs ms',
        if (tools > 0) '$tools tool ${tools == 1 ? 'call' : 'calls'}',
        if (commands > 0)
          '$commands ${commands == 1 ? 'command' : 'commands'} ran',
      ].join('    '),
    ));
  }

  void _trackScroll() {
    final following = _scroll.position.extentAfter < 72;
    if (_following != following) setState(() => _following = following);
  }

  void _jumpToLatest() {
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  Future<void> _copyConversation() => Clipboard.setData(
    ClipboardData(
      text: _transcript
          .map((item) => '${item.label}\n${item.text}')
          .join('\n\n'),
    ),
  );

  void _appendAgentUpdate(String json) {
    final value = jsonDecode(json);
    if (value is! Map<String, dynamic>) return;
    final kind = value['sessionUpdate'];
    if (value['entries'] case final List entries when kind == 'plan') {
      _plan = entries.whereType<Map<String, dynamic>>().toList();
      return;
    }
    final content = value['content'];
    final text = content is Map ? content['text'] : null;
    final label = switch (kind) {
      // A submitted prompt already has its own bubble, including any steering label.
      'user_message_chunk' when !_turnHasRecordedPrompt => 'You',
      'agent_message_chunk' => 'Agent',
      'agent_thought_chunk' => 'Reasoning',
      'tool_call' || 'tool_call_update' => 'Tool',
      _ => null,
    };
    if (label == null) return;
    if (label == 'Tool') {
      final id = value['toolCallId'];
      final previous = id is String ? _tools[id] : null;
      if (previous == null &&
          value.containsKey('sexyTerminalElapsedMs') &&
          !value.containsKey('status')) {
        return;
      }
      final title = value['title'] is String
          ? value['title'] as String
          : previous?.title ?? 'Tool call';
      final status = value['status'] is String
          ? value['status'] as String
          : previous?.status ?? '';
      final detail = _toolDetail(value, previous?.detail ?? '');
      final elapsedMs = value['sexyTerminalElapsedMs'] is int
          ? value['sexyTerminalElapsedMs'] as int
          : previous?.elapsedMs;
      final outputValue = value['rawOutput'];
      final rawExit = outputValue is Map
          ? outputValue['exitCode'] ?? outputValue['exit_code']
          : null;
      final exitCode = rawExit is int ? rawExit : previous?.exitCode;
      final index = previous?.index ?? _transcript.length;
      if (value['kind'] == 'execute') _commandRows.add(index);
      final previousOutput = _toolOutputs[index];
      final output = (
        content: content is List
            ? _toolContent(content)
            : previousOutput?.content ?? '',
        raw: value.containsKey('rawOutput')
            ? _toolRawOutput(value['rawOutput'])
            : previousOutput?.raw ?? '',
      );
      if (output.content.isNotEmpty || output.raw.isNotEmpty) {
        _toolOutputs[index] = output;
      } else {
        _toolOutputs.remove(index);
      }
      final item = (
        label: label,
        text: [
          title,
          detail,
          if (status.isNotEmpty) status.replaceAll('_', ' '),
          if (elapsedMs != null) '${(elapsedMs / 1000).toStringAsFixed(1)} s',
        ].where((part) => part.isNotEmpty).join(' · '),
      );
      if (previous == null) {
        _transcript.add(item);
      } else {
        _transcript[index] = item;
      }
      if (id is String) {
        _tools[id] = (
          index: index,
          title: title,
          status: status,
          detail: detail,
          elapsedMs: elapsedMs,
          exitCode: exitCode,
        );
      }
    } else if (text is String && text.isNotEmpty) {
      if (_transcript.isNotEmpty && _transcript.last.label == label) {
        final last = _transcript.removeLast();
        _transcript.add((label: label, text: last.text + text));
      } else {
        _transcript.add((label: label, text: text));
      }
    }
  }

  String _toolContent(List<dynamic> blocks) => [
    for (final block in blocks)
      if (block case {
        'type': 'content',
        'content': {'type': 'text', 'text': final String text},
      })
        text,
  ].join('\n');

  String _toolRawOutput(Object? output) {
    if (output == null) return '';
    if (output is String) return output;
    if (output is Map<String, dynamic>) {
      final stdout = output['stdout'] ?? output['output'];
      final stderr = output['stderr'];
      final exitCode = output['exitCode'] ?? output['exit_code'];
      if (stdout is String || stderr is String || exitCode is int) {
        return [
          if (stdout is String && stdout.isNotEmpty) stdout,
          if (stderr is String && stderr.isNotEmpty) 'stderr:\n$stderr',
          if (exitCode is int) 'Exit code: $exitCode',
        ].join('\n');
      }
    }
    return const JsonEncoder.withIndent('  ').convert(output);
  }

  String _toolDetail(Map<String, dynamic> value, String previous) {
    final input = value['rawInput'] ?? value['input'];
    if (input is Map) {
      for (final key in const ['path', 'file', 'filePath', 'command', 'cmd']) {
        final candidate = input[key];
        if (candidate is String && candidate.isNotEmpty) return candidate;
      }
      if (input.isNotEmpty) {
        return input.entries
            .map((entry) => '${entry.key}: ${entry.value}')
            .join(', ');
      }
    }
    final locations = value['locations'];
    if (locations is List && locations.isNotEmpty && locations.first is Map) {
      final first = locations.first as Map;
      final path = first['path'] ?? first['uri'];
      if (path is String) return path;
    }
    return previous;
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _connect() => _perform(() async {
    if (!_attached) {
      final info = await _client.attachAgentSession(
        _tab.reference,
        options: _agentCallOptions,
      );
      if (!mounted) return;
      _conversation = info;
      _watch(info.id);
    } else {
      await _client.startAgentSession(
        _tab.reference,
        options: _agentCallOptions,
      );
    }
  });

  Future<void> _send() => _perform(() async {
    final text = _prompt.text;
    if (text.trim().isEmpty) return;
    _closePickers();
    await _client.sendPrompt(
      rpc.SendPromptRequest(
        conversationId: _conversation!.id,
        text: text,
        steer: _canSteer && _steer,
      ),
      options: _agentCallOptions,
    );
    if (mounted && _prompt.text == text) _prompt.clear();
  });

  Future<void> _setConfig(Map<String, dynamic> option, Object value) =>
      _perform(() async {
        final conversationId = _conversation!.id;
        if (option['nativeMode'] == true && value is String) {
          await _client.setSessionMode(
            rpc.SetSessionModeRequest(
              conversationId: conversationId,
              modeId: value,
            ),
            options: _agentCallOptions,
          );
          return;
        }
        await _client.setSessionConfigOption(
          rpc.SetSessionConfigOptionRequest(
            conversationId: conversationId,
            configId: option['id'] as String,
            selectValue: value is String ? value : null,
            booleanValue: value is bool ? value : null,
          ),
          options: _agentCallOptions,
        );
      });

  Widget _buildPlan() {
    final completed = _plan
        .where((entry) => entry['status'] == 'completed')
        .length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: launcherPanel,
        border: Border.all(color: launcherBorder),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AgentPickerRow(
            onPressed: () => setState(() => _planExpanded = !_planExpanded),
            child: Row(
              children: [
                Icon(
                  _planExpanded ? Icons.expand_more : Icons.chevron_right,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Plan · $completed/${_plan.length}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          if (_planExpanded)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 124),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                shrinkWrap: true,
                children: [
                  for (final entry in _plan)
                    if (entry['content'] case final String content)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 6,
                          children: [
                            Icon(
                              switch (entry['status']) {
                                'completed' => Icons.check_circle_outline,
                                'in_progress' => Icons.play_circle_outline,
                                _ => Icons.radio_button_unchecked,
                              },
                              size: 13,
                              color: switch (entry['status']) {
                                'completed' => launcherGreen,
                                'in_progress' => MacosTheme.of(
                                  context,
                                ).primaryColor,
                                _ => _agentMuted,
                              },
                              semanticLabel: switch (entry['status']) {
                                'completed' => 'Completed',
                                'in_progress' => 'In progress',
                                _ => 'Pending',
                              },
                            ),
                            Expanded(
                              child: Text(
                                content,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _insertNewline() {
    final value = _prompt.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    final text = value.text.replaceRange(start, end, '\n');
    _prompt.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + 1),
    );
    _onPromptChanged(text);
  }

  void _insertCommand(String name) {
    _closePickers();
    final text = '/$name ';
    _prompt.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _promptFocus.requestFocus();
  }

  Future<void> _answerElicitation(
    rpc.Elicitation form,
    Map<String, Object?>? content,
  ) async {
    try {
      await _client.answerElicitation(
        rpc.AnswerElicitationRequest(
          conversationId: _conversation!.id,
          elicitationId: form.id,
          contentJson: content == null ? null : jsonEncode(content),
          decline: content == null ? rpc.DeclineElicitation() : null,
        ),
        options: _agentCallOptions,
      );
    } on GrpcError catch (error) {
      if (error.code != StatusCode.notFound) rethrow;
      if (mounted) setState(() => _elicitations.remove(form.id));
    }
  }

  Future<void> _answer(rpc.Permission permission, String? option) =>
      _perform(() async {
        await _client.answerPermission(
          rpc.AnswerPermissionRequest(
            conversationId: _conversation!.id,
            permissionId: permission.id,
            optionId: option,
            cancel: option == null ? rpc.CancelPermission() : null,
          ),
          options: _agentCallOptions,
        );
      });

  @override
  void dispose() {
    unawaited(_updates?.cancel());
    _prompt.dispose();
    _promptFocus.dispose();
    _scroll.removeListener(_trackScroll);
    _scroll.dispose();
    _commandScroll.dispose();
    super.dispose();
  }

  Widget _composerActions() => ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.all(5),
    children: [
      if (_AgentSessionOptions._commands(_metadata).isNotEmpty)
        _AgentPickerRow(
          onPressed: () {
            setState(() {
              _showActions = false;
              _showCommands = true;
              _commandIndex = 0;
            });
            _promptFocus.requestFocus();
          },
          child: const Row(
            spacing: 8,
            children: [Icon(Icons.terminal, size: 14), Text('Commands')],
          ),
        ),
      if (_transcript.isNotEmpty)
        _AgentPickerRow(
          onPressed: () {
            _closePickers();
            unawaited(_copyConversation());
          },
          child: const Row(
            spacing: 8,
            children: [
              Icon(Icons.copy_outlined, size: 14),
              Text('Copy transcript'),
            ],
          ),
        ),
    ],
  );

  Widget _composerButton({
    required String tooltip,
    required Color background,
    required IconData icon,
    required VoidCallback? onPressed,
    Color color = _agentForeground,
  }) => MacosTooltip(
    message: tooltip,
    child: MacosIconButton(
      semanticLabel: tooltip,
      boxConstraints: const BoxConstraints.tightFor(width: 26, height: 26),
      borderRadius: BorderRadius.circular(4),
      padding: EdgeInsets.zero,
      backgroundColor: background,
      disabledColor: background,
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 15),
    ),
  );

  Widget _composerFooter() {
    final turns = _transcript.where((item) => item.label == 'You').length;
    final usage = _AgentSessionOptions._decode(_metadata?.usageJson ?? '');
    const style = TextStyle(color: _agentMuted, fontSize: 11);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 9,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('$turns ${turns == 1 ? 'turn' : 'turns'}', style: style),
              Text(_tab.agentName, style: style),
              if (usage case {'used': final int used, 'size': final int size}
                  when size > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    SizedBox(
                      width: 44,
                      child: LinearProgressIndicator(
                        value: (used / size).clamp(0.0, 1.0),
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                        color: const Color(0xffa8c6ff),
                        backgroundColor: const Color(0xff484848),
                      ),
                    ),
                    Text(
                      '$used / $size tokens (${(100 * used / size).round()}%)',
                      style: style,
                    ),
                  ],
                ),
            ],
          ),
          Text(
            _elicitations.isNotEmpty
                ? 'Answer the question to continue'
                : 'Shift+Enter for a new line',
            style: style,
          ),
        ],
      ),
    );
  }

  Widget _agentHeader() => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 8),
    child: Row(
      spacing: 8,
      children: [
        _AgentLogo(
          id: _tab.reference.agentId,
          name: _tab.agentName,
          color: _agentMuted,
        ),
        Expanded(
          child: Text(
            _tab.agentName,
            style: const TextStyle(
              fontSize: 12,
              color: _agentMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildSessionStatus({required bool centered}) {
    final conversation = _conversation;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Wrap(
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              conversation?.workingDirectory ?? _tab.reference.workingDirectory,
              textAlign: centered ? TextAlign.center : TextAlign.start,
            ),
            if (conversation != null)
              Text(conversation.state.name.toLowerCase()),
            if (!_attached || _ended)
              PushButton(
                controlSize: ControlSize.regular,
                onPressed:
                    _busy ||
                        conversation?.state == rpc.ConversationState.STARTING
                    ? null
                    : _connect,
                child: Text(!_attached ? 'Reconnect' : 'Start session'),
              ),
            if (_transcript.isNotEmpty)
              _AgentIconButton(
                tooltip: 'Copy conversation',
                onPressed: _copyConversation,
                icon: const Icon(Icons.copy_outlined, size: 18),
              ),
          ],
        ),
        if (_error case final error?)
          SelectableText(
            error,
            textAlign: centered ? TextAlign.center : TextAlign.start,
          ),
        if (conversation != null && conversation.error.isNotEmpty)
          SelectableText(
            conversation.error,
            textAlign: centered ? TextAlign.center : TextAlign.start,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final conversation = _conversation;
    if ((_ended || !_attached) &&
        _transcript.isEmpty &&
        _plan.isEmpty &&
        !_historyTruncated) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: _buildSessionStatus(centered: true),
          ),
        ),
      );
    }
    final canSend = conversation != null && _attached && !_ended && !_busy;
    final canChange =
        canSend &&
        conversation.state == rpc.ConversationState.IDLE &&
        conversation.queuedPrompts == 0;
    final commandsOpen =
        _showCommands &&
        !_ended &&
        _AgentSessionOptions._commands(_metadata).isNotEmpty;
    final commands = commandsOpen
        ? _matchingCommands
        : <Map<String, dynamic>>[];
    final selectedCommand = commands.isEmpty
        ? 0
        : _commandIndex.clamp(0, commands.length - 1);
    final optionGroups = _AgentSessionOptions._groupOptions(_metadata);
    final settingsOptions = optionGroups[_settingsGroup];
    final settingsOpen = !_ended && settingsOptions != null;
    final actionsOpen = !_ended && _showActions;
    final models = optionGroups['model'];
    final model = models?.firstOrNull;
    final modelChoice = _AgentSessionOptions._choices(model?['options'])
        .where((choice) => choice['value'] == model?['currentValue'])
        .firstOrNull;
    final modelLabel = modelChoice?['name'] as String? ?? 'Model';
    final hasSettings = optionGroups['other']?.isNotEmpty ?? false;
    void submit() {
      if (commandsOpen) {
        if (commands.isNotEmpty) {
          _insertCommand(
            commands[_commandIndex.clamp(0, commands.length - 1)]['name']
                as String,
          );
        }
      } else if (canSend) {
        unawaited(_send());
      }
    }

    final toolRows = {for (final tool in _tools.values) tool.index: tool};
    final rows = <(int, int)>[];
    for (var index = 0; index < _transcript.length;) {
      var end = index + 1;
      if (_transcript[index].label == 'Tool') {
        final commands = _commandRows.contains(index);
        while (end < _transcript.length &&
            _transcript[end].label == 'Tool' &&
            _commandRows.contains(end) == commands) {
          end++;
        }
      }
      rows.add((index, end));
      index = end;
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (_ended ||
                  !_attached ||
                  _error != null ||
                  conversation?.error.isNotEmpty == true)
                _buildSessionStatus(centered: false),
              if (_plan.isNotEmpty) _buildPlan(),
              if (_historyTruncated)
                const Text('Older conversation history expired.'),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            SelectionArea(
                              child: ListView.builder(
                                controller: _scroll,
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  20,
                                  12,
                                  28,
                                ),
                                itemCount: rows.length,
                                itemBuilder: (context, rowIndex) {
                                  final (index, end) = rows[rowIndex];
                                  final item = _transcript[index];
                                  final startsAgent =
                                      !item.label.startsWith('You') &&
                                      (index == 0 ||
                                          _transcript[index - 1].label
                                              .startsWith('You'));
                                  Widget withHeader(Widget child) => startsAgent
                                      ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [_agentHeader(), child],
                                        )
                                      : child;
                                  if (item.label == 'Tool') {
                                    final commands = Iterable<int>.generate(
                                      end - index,
                                      (offset) => index + offset,
                                    ).every(_commandRows.contains);
                                    return withHeader(
                                      _ActivityDisclosure(
                                        key: PageStorageKey((
                                          conversation?.id,
                                          index,
                                          'tools',
                                        )),
                                        title: commands
                                            ? 'Ran commands'
                                            : 'Called tools',
                                        icon: commands
                                            ? Icons.terminal
                                            : Icons.build_outlined,
                                        trailing: commands
                                            ? "${end - index} commands ran"
                                            : "${end - index} tool ${end - index == 1 ? "call" : "calls"}",
                                        children: [
                                          for (var i = index; i < end; i++)
                                            _ToolResult(
                                              key: PageStorageKey((
                                                conversation?.id,
                                                i,
                                                'output',
                                              )),
                                              title: toolRows[i] == null
                                                  ? _transcript[i].text
                                                  : [
                                                          toolRows[i]!.title,
                                                          toolRows[i]!.detail,
                                                        ]
                                                        .where(
                                                          (part) =>
                                                              part.isNotEmpty,
                                                        )
                                                        .join(' · '),
                                              status: toolRows[i]?.status ?? '',
                                              elapsedMs: toolRows[i]?.elapsedMs,
                                              exitCode: toolRows[i]?.exitCode,
                                              command: _commandRows.contains(i),
                                              content:
                                                  _toolOutputs[i]?.content ??
                                                  '',
                                              raw: _toolOutputs[i]?.raw ?? '',
                                            ),
                                        ],
                                      ),
                                    );
                                  }
                                  return withHeader(
                                    _ChatMessage(
                                      key: ValueKey((
                                        conversation?.id,
                                        index,
                                        item.label,
                                      )),
                                      label: item.label,
                                      text: item.text,
                                      copyText: _turnReplies[index],
                                      showReplyCopy: !_turnReplies.containsKey(
                                        index + 1,
                                      ),
                                      streaming:
                                          _running &&
                                          index == _transcript.length - 1,
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (!_following)
                              Positioned(
                                right: 12,
                                bottom: 12,
                                child: _AgentIconButton(
                                  tooltip: 'Jump to latest',
                                  onPressed: _jumpToLatest,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 20,
                                  ),
                                ),
                              ),
                            if (commandsOpen || settingsOpen || actionsOpen)
                              Positioned.fill(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 248,
                                    ),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: _agentPicker,
                                          border: Border.all(
                                            color: launcherBorder,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: commandsOpen
                                            ? _commandList(
                                                commands,
                                                selectedCommand,
                                              )
                                            : actionsOpen
                                            ? _composerActions()
                                            : _AgentSettingsList(
                                                key: ValueKey(_settingsGroup),
                                                onClose:
                                                    _settingsGroup == 'other'
                                                    ? _closePickers
                                                    : null,
                                                options:
                                                    settingsOptions ?? const [],
                                                expandSingleOption:
                                                    _settingsGroup != 'other',
                                                canChange: canChange,
                                                onChange: _setConfig,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_permissions.isNotEmpty || _elicitations.isNotEmpty)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: constraints.maxHeight * 0.55,
                          ),
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              for (final form in _elicitations.values)
                                _AgentElicitationForm(
                                  key: ValueKey(form.id),
                                  form: form,
                                  onAnswer: (content) =>
                                      _answerElicitation(form, content),
                                ),
                              for (final permission in _permissions.values)
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: launcherPanel,
                                    border: Border.all(color: launcherBorder),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('Agent permission request'),
                                        SelectableText(permission.toolCallJson),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            for (final option
                                                in permission.options)
                                              PushButton(
                                                controlSize: ControlSize.small,
                                                secondary: true,
                                                onPressed: canSend
                                                    ? () => _answer(
                                                        permission,
                                                        option.id,
                                                      )
                                                    : null,
                                                child: Text(option.label),
                                              ),
                                            PushButton(
                                              controlSize: ControlSize.small,
                                              secondary: true,
                                              onPressed: canSend
                                                  ? () => _answer(
                                                      permission,
                                                      null,
                                                    )
                                                  : null,
                                              child: const Text(
                                                'Dismiss request',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (conversation != null && !_ended)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: _agentComposer,
                    border: Border.all(color: launcherBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(7, 8, 7, 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CallbackShortcuts(
                          bindings: {
                            const SingleActivator(LogicalKeyboardKey.enter):
                                submit,
                            const SingleActivator(
                              LogicalKeyboardKey.numpadEnter,
                            ): submit,
                            const SingleActivator(
                              LogicalKeyboardKey.enter,
                              shift: true,
                            ): _insertNewline,
                            const SingleActivator(
                              LogicalKeyboardKey.numpadEnter,
                              shift: true,
                            ): _insertNewline,
                            if (commandsOpen) ...{
                              const SingleActivator(
                                LogicalKeyboardKey.arrowUp,
                              ): () =>
                                  _moveCommand(-1, commands.length),
                              const SingleActivator(
                                LogicalKeyboardKey.arrowDown,
                              ): () =>
                                  _moveCommand(1, commands.length),
                            },
                            if (commandsOpen || settingsOpen || actionsOpen)
                              const SingleActivator(LogicalKeyboardKey.escape):
                                  _closePickers,
                          },
                          child: MacosTextField(
                            controller: _prompt,
                            focusNode: _promptFocus,
                            minLines: 3,
                            maxLines: 5,
                            placeholder: 'Message the agent',
                            onChanged: _onPromptChanged,
                            decoration: const BoxDecoration(),
                            focusedDecoration: null,
                            cursorColor: _agentForeground,
                            padding: const EdgeInsets.fromLTRB(3, 3, 3, 6),
                            placeholderStyle: const TextStyle(
                              color: _agentMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        LayoutBuilder(
                          builder: (context, constraints) => Row(
                            spacing: 6,
                            children: [
                              _composerButton(
                                tooltip: 'Composer actions',
                                background: const Color(0xff383838),
                                icon: Icons.add,
                                onPressed: () {
                                  setState(() {
                                    _showActions = !actionsOpen;
                                    _showCommands = false;
                                    _settingsGroup = null;
                                  });
                                  _promptFocus.requestFocus();
                                },
                              ),
                              Expanded(
                                child: Text(
                                  conversation.workingDirectory,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _agentMuted,
                                    fontSize: 11,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              if (hasSettings)
                                Flexible(
                                  flex: 2,
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: _AgentPickerRow(
                                      shrinkWrap: true,
                                      onPressed: () {
                                        setState(() {
                                          _settingsGroup =
                                              _settingsGroup == 'other'
                                              ? null
                                              : 'other';
                                          _showActions = false;
                                          _showCommands = false;
                                        });
                                        _promptFocus.requestFocus();
                                      },
                                      child: const Text(
                                        'More options',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ),
                                ),
                              if (model != null)
                                MacosTooltip(
                                  message: 'Model',
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: (constraints.maxWidth * .48)
                                          .clamp(0.0, 240.0),
                                    ),
                                    child: _AgentPickerRow(
                                      shrinkWrap: true,
                                      background: const Color(0xff323232),
                                      selected: _settingsGroup == 'model',
                                      onPressed: () => setState(() {
                                        _settingsGroup =
                                            _settingsGroup == 'model'
                                            ? null
                                            : 'model';
                                        _showActions = false;
                                        _showCommands = false;
                                      }),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: 5,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              modelLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const Icon(
                                            Icons.keyboard_arrow_down,
                                            size: 13,
                                            color: _agentMuted,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              if (_canSteer)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 4,
                                  children: [
                                    MacosCheckbox(
                                      value: _steer,
                                      onChanged: (value) =>
                                          setState(() => _steer = value),
                                    ),
                                    const Text(
                                      'Steer',
                                      style: TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              if (_running && _attached)
                                _AgentIconButton(
                                  tooltip: 'Stop',
                                  onPressed: _busy
                                      ? null
                                      : () => _perform(() async {
                                          await _client.cancelTurn(
                                            rpc.ConversationRef(
                                              conversationId: conversation.id,
                                            ),
                                            options: _agentCallOptions,
                                          );
                                        }),
                                  icon: const Icon(Icons.stop_rounded),
                                ),
                              ListenableBuilder(
                                listenable: _prompt,
                                builder: (context, child) {
                                  final enabled =
                                      canSend && _prompt.text.trim().isNotEmpty;
                                  return _composerButton(
                                    tooltip: _running && !(_canSteer && _steer)
                                        ? 'Queue prompt'
                                        : 'Send',
                                    background: enabled
                                        ? const Color(0xff48576c)
                                        : const Color(0xff353d4b),
                                    color: enabled
                                        ? _agentForeground
                                        : const Color(0xffaab6c8),
                                    icon: Icons.arrow_upward_rounded,
                                    onPressed: enabled ? _send : null,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (conversation != null && !_ended) _composerFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatMessage extends StatelessWidget {
  const _ChatMessage({
    super.key,
    required this.label,
    required this.text,
    required this.streaming,
    this.copyText,
    required this.showReplyCopy,
  });

  final String label;
  final String text;
  final bool streaming;
  final String? copyText;
  final bool showReplyCopy;

  Widget _copyButton(String value) => _AgentPickerRow(
    shrinkWrap: true,
    onPressed: () => unawaited(Clipboard.setData(ClipboardData(text: value))),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(Icons.copy_outlined, size: 12, color: _agentMuted),
        Text('Copy', style: TextStyle(color: _agentMuted, fontSize: 11)),
      ],
    ),
  );

  Widget _markdown(BuildContext context, {Color? color, double? fontSize}) {
    final foreground = color ?? _agentForeground;
    final theme = ThemeData.from(
      colorScheme: ColorScheme.dark(
        primary: MacosTheme.of(context).primaryColor,
        surface: const Color(0xff121314),
        onSurface: foreground,
        onSurfaceVariant: _agentMuted,
        surfaceContainer: launcherPanel,
        surfaceContainerHigh: _agentComposer,
        surfaceContainerHighest: _agentPicker,
        outline: launcherBorder,
        outlineVariant: launcherBorder,
      ),
    );
    return Theme(
      data: theme,
      child: GptMarkdown(
        text,
        style: MacosTheme.of(context).typography.body
            .copyWith(fontSize: fontSize, height: 1.55, color: foreground),
        styleSheet: GptMarkdownStyleSheet(
          table: TableStyle(
            headerBackground: _agentPicker,
            borderColor: launcherBorder,
          ),
          codeBlock: CodeBlockStyle(
            backgroundColor: launcherPanel,
            borderColor: launcherBorder,
            textColor: foreground,
          ),
        ),
        inlineCodeStyle: InlineCodeStyle(
          color: foreground,
          backgroundColor: _agentComposer,
          fontFamily: 'monospace',
        ),
        useDollarSignsForLatex: true,
        isStreaming: streaming,
        html: false,
        imageBuilder: (context, url, width, height) => Text(url),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    final heading = theme.typography.caption1.copyWith(color: _agentMuted);
    if (label == 'Action summary') {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: launcherBorder)),
        ),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(color: _agentMuted, fontSize: 11),
              ),
            ),
            if (copyText case final reply?) _copyButton(reply),
          ],
        ),
      );
    }
    if (label == 'Reasoning') {
      return _ActivityDisclosure(
        title: 'Think',
        icon: Icons.psychology_outlined,
        children: [_markdown(context, color: _agentMuted, fontSize: 10)],
      );
    }
    if (label.startsWith('You')) {
      return Container(
        padding: const EdgeInsets.only(top: 6, bottom: 14),
        margin: const EdgeInsets.only(bottom: 5),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: launcherBorder)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: launcherBorder),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.person_outline,
                    size: 12,
                    color: _agentMuted,
                  ),
                ),
                Text(
                  label,
                  style: heading.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            Text(
              text,
              textAlign: TextAlign.right,
              style: const TextStyle(color: _agentForeground, height: 1.45),
            ),
            _copyButton(text),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          if (label == 'Agent') ...[
            _markdown(context),
            if (showReplyCopy)
              Align(alignment: Alignment.centerRight, child: _copyButton(text)),
          ] else ...[
            Text(label, style: heading.copyWith(fontSize: 10)),
            Text(text, style: TextStyle(fontSize: 10, color: _agentMuted)),
          ],
        ],
      ),
    );
  }
}

class _ActivityDisclosure extends StatefulWidget {
  const _ActivityDisclosure({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.trailing,
    this.trailingWidget,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final String? trailing;
  final Widget? trailingWidget;

  @override
  State<_ActivityDisclosure> createState() => _ActivityDisclosureState();
}

class _ActivityDisclosureState extends State<_ActivityDisclosure> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        expanded: _expanded,
        child: _AgentPickerRow(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Row(
            spacing: 6,
            children: [
              Icon(
                _expanded ? Icons.expand_more : Icons.chevron_right,
                size: 13,
                color: _agentMuted,
              ),
              Icon(widget.icon, size: 12, color: _agentMuted),
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(fontSize: 10, color: _agentMuted),
                ),
              ),
              if (widget.trailing case final trailing?)
                Text(
                  trailing,
                  style: const TextStyle(fontSize: 10, color: _agentMuted),
                ),
              if (widget.trailingWidget case final trailing?) trailing,
            ],
          ),
        ),
      ),
      if (_expanded)
        Container(
          margin: const EdgeInsets.only(left: 17, bottom: 3),
          padding: const EdgeInsets.only(left: 6),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: launcherBorder)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: widget.children,
          ),
        ),
    ],
  );
}

class _ToolResult extends StatelessWidget {
  const _ToolResult({
    super.key,
    required this.title,
    required this.status,
    required this.elapsedMs,
    required this.exitCode,
    required this.command,
    required this.content,
    required this.raw,
  });

  final String title;
  final String status;
  final int? elapsedMs;
  final int? exitCode;
  final bool command;
  final String content;
  final String raw;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 10, color: _agentMuted);
    final code = exitCode;
    final duration = elapsedMs;
    final statusLabel = switch (status) {
      'completed' => 'Completed',
      'failed' => 'Failed',
      'in_progress' => 'In progress',
      'pending' => 'Pending',
      _ => status,
    };
    final statusColor = switch (status) {
      'completed' => launcherGreen,
      'failed' => const Color(0xffff7b82),
      'in_progress' => MacosTheme.of(context).primaryColor,
      _ => _agentMuted,
    };
    final output = [
      if (content.isNotEmpty) content,
      if (raw.isNotEmpty && raw.trim() != content.trim()) raw,
    ].join('\n\n');
    return _ActivityDisclosure(
      title: title,
      icon: command ? Icons.terminal : Icons.build_outlined,
      trailingWidget: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          if (statusLabel.isNotEmpty) ...[
            Icon(Icons.circle, size: 5, color: statusColor),
            Text(
              code == null ? statusLabel : '$statusLabel (exit $code)',
              style: style,
            ),
          ],
          if (duration != null) Text('$duration ms', style: style),
        ],
      ),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(6),
          color: launcherPanel,
          child: Text(
            output.isEmpty ? '(no output)' : output,
            style: style.copyWith(fontFamily: 'monospace', height: 1.4),
          ),
        ),
      ],
    );
  }
}
