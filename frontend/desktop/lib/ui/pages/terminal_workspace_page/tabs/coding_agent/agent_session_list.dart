part of 'coding_agent_tab.dart';

class _AgentSessionList extends StatefulWidget {
  const _AgentSessionList({required this.tab});

  final CodingAgentTab tab;
  DaemonWorkspace get workspace => tab.workspace;

  @override
  State<_AgentSessionList> createState() => _AgentSessionListState();
}

class _AgentSessionListState extends State<_AgentSessionList> {
  List<rpc.Agent> _catalog = [];
  Map<String, List<rpc.AgentSessionInfo>> _reported = {};
  Map<String, String> _listingErrors = {};
  _AgentChatSession? _selected;
  final _expandedInstall = <String>{};
  bool _busy = false;
  bool _refreshing = false;
  int _loadRevision = 0;
  String? _error;

  rpc.AgentConversationsClient get _client =>
      widget.workspace.connection.agents;

  @override
  void initState() {
    super.initState();
    unawaited(_perform(() => _load(restore: true)));
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _load({bool restore = false}) async {
    final revision = ++_loadRevision;
    final catalogOptions = CallOptions(timeout: const Duration(seconds: 5));
    final (catalog, sessions) = await (
      _client.listAgents(rpc.ListAgentsRequest(), options: catalogOptions),
      restore
          ? _client.listWorkspaceAgents(
              rpc.ListWorkspaceAgentsRequest(workspace: widget.workspace.name),
              options: catalogOptions,
            )
          : Future.value(rpc.ListWorkspaceAgentsResponse()),
    ).wait;
    if (!mounted || revision != _loadRevision) return;
    final reported = <String, List<rpc.AgentSessionInfo>>{};
    final errors = <String, String>{};
    await Future.wait([
      for (final agent in catalog.agents)
        if (agent.availability == rpc.Availability.READY)
          () async {
            try {
              reported[agent.id] = await _listAgentSessions(agent.id);
            } catch (error) {
              if (error is! GrpcError ||
                  (error.code != StatusCode.unimplemented &&
                      error.code != StatusCode.failedPrecondition)) {
                errors[agent.id] =
                    error is GrpcError &&
                        error.code == StatusCode.deadlineExceeded
                    ? 'Refresh timed out. Showing previously loaded sessions.'
                    : '$error';
              }
              if (_reported[agent.id] case final previous?)
                reported[agent.id] = previous;
            }
          }(),
    ]);
    if (!mounted || revision != _loadRevision) return;
    setState(() {
      _catalog = catalog.agents;
      _reported = reported;
      _listingErrors = errors;
      if (!_busy) _error = null;
    });
    final saved = sessions.agents
        .where((entry) => entry.id == widget.tab.entryId)
        .firstOrNull;
    if (restore && saved != null) {
      final item = reported[saved.agentId]
          ?.where((item) => item.session.sessionId == saved.sessionId)
          .firstOrNull;
      if (item != null) {
        await _attachReported(item.session, _reportedTitle(item), save: false);
      }
    }
  }

  Future<List<rpc.AgentSessionInfo>> _listAgentSessions(String agentId) async {
    final sessions = <String, rpc.AgentSessionInfo>{};
    final cursors = <String>{};
    final elapsed = Stopwatch()..start();
    String? cursor;
    do {
      final remaining = const Duration(seconds: 5) - elapsed.elapsed;
      if (remaining <= Duration.zero) {
        throw GrpcError.deadlineExceeded('Agent session listing timed out');
      }
      final page = await _client.listAgentSessions(
        rpc.ListAgentSessionsRequest(agentId: agentId, cursor: cursor),
        options: CallOptions(timeout: remaining),
      );
      for (final item in page.sessions) {
        if (item.hasSession()) sessions[item.session.sessionId] = item;
      }
      cursor = page.hasNextCursor() ? page.nextCursor : null;
    } while (cursor != null &&
        cursor.isNotEmpty &&
        cursors.add(cursor) &&
        mounted);
    return sessions.values.toList();
  }

  Future<void> _openReported(rpc.AgentSessionInfo item) =>
      _perform(() => _attachReported(item.session, _reportedTitle(item)));

  Future<void> _attachReported(
    rpc.AgentSessionRef session,
    String title, {
    bool save = true,
  }) async {
    final conversation = await _client.attachAgentSession(
      session,
      options: _agentCallOptions,
    );
    if (!mounted) return;
    await _showChat(session, title, conversation, save: save);
  }

  Future<void> _showChat(
    rpc.AgentSessionRef session,
    String title,
    rpc.Conversation conversation, {
    bool save = true,
  }) async {
    if (save) await widget.tab.save(session);
    if (mounted && !widget.tab._closing) {
      setState(
        () => _selected = _AgentChatSession(
          session,
          title,
          _catalog
                  .where((agent) => agent.id == session.agentId)
                  .firstOrNull
                  ?.name ??
              session.agentId,
          _client,
          conversation,
        ),
      );
    }
  }

  Future<void> _forkReported(rpc.AgentSessionInfo item) => _perform(() async {
    final result = await _client.forkAgentSession(
      item.session,
      options: _agentCallOptions,
    );
    if (!mounted) return;
    switch (result.whichOutcome()) {
      case rpc.ForkAgentSessionResponse_Outcome.session:
        await _attachReported(result.session, '${_reportedTitle(item)} · Fork');
      case rpc.ForkAgentSessionResponse_Outcome.unsupportedReason:
        setState(() => _error = result.unsupportedReason);
      case rpc.ForkAgentSessionResponse_Outcome.notSet:
        setState(() => _error = 'The daemon did not return a fork result.');
    }
  });

  String _reportedTitle(rpc.AgentSessionInfo item) =>
      item.title.isEmpty ? item.session.sessionId : item.title;

  Future<void> _changeExecution(
    rpc.AgentSessionInfo item,
    bool running,
  ) => _perform(() async {
    if (running) {
      await _client.stopAgentSession(item.session, options: _agentCallOptions);
    } else {
      await _client.startAgentSession(item.session, options: _agentCallOptions);
    }
    await _load();
  });

  Widget _reportedRow(rpc.AgentSessionInfo item) {
    final state = item.conversation.state;
    final running =
        state == rpc.ConversationState.IDLE ||
        state == rpc.ConversationState.RUNNING ||
        state == rpc.ConversationState.CANCELLING ||
        state == rpc.ConversationState.STARTING;
    return LayoutBuilder(
      builder: (context, constraints) => _sessionMenu(
        title: _reportedTitle(item),
        onPressed: _busy ? null : () => _openReported(item),
        actions: [
          AppContextMenuAction(
            label: running ? 'Stop session' : 'Start session',
            icon: running ? Icons.stop_outlined : Icons.play_arrow_outlined,
            onSelected: () => unawaited(_changeExecution(item, running)),
          ),
          AppContextMenuAction(
            label: 'Fork session',
            icon: Icons.call_split,
            onSelected: () => unawaited(_forkReported(item)),
          ),
        ],
        children: [
          Expanded(
            child: MacosTooltip(
              message: constraints.maxWidth < 360
                  ? '${_reportedTitle(item)}\n${item.session.workingDirectory}'
                  : _reportedTitle(item),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 3, 4, 3),
                child: _sessionLabel(_reportedTitle(item), Icons.chat_outlined),
              ),
            ),
          ),
          if (constraints.maxWidth >= 360)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (constraints.maxWidth * .24).clamp(0.0, 144.0),
              ),
              child: MacosTooltip(
                message: item.session.workingDirectory,
                child: Text(
                  item.session.workingDirectory,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _agentMuted, fontSize: 12),
                ),
              ),
            ),
          const SizedBox(width: 6),
          Text(
            '${running ? 'Started' : 'Stopped'} · ${item.conversation.attachedViews} UIs',
            style: TextStyle(
              color: running ? launcherGreen : _agentMuted,
              fontSize: 12,
            ),
          ),
          _AgentIconButton(
            tooltip: running ? 'Stop session' : 'Start session',
            icon: Icon(
              running ? Icons.stop_outlined : Icons.play_arrow_outlined,
              size: 15,
              color: _agentMuted,
            ),
            onPressed: _busy ? null : () => _changeExecution(item, running),
          ),
        ],
      ),
    );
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

  Future<void> _create(rpc.Agent agent) => _perform(() async {
    final conversation = await _createAgentSession(context, _client, agent);
    if (!mounted || conversation == null) return;
    final reference = rpc.AgentSessionRef(
      agentId: agent.id,
      sessionId: conversation.agentSessionId,
      workingDirectory: conversation.workingDirectory,
    );
    await _showChat(reference, agent.name, conversation);
  });

  Future<void> _returnToList() => _perform(() async {
    await widget.tab.clearSession();
    if (!mounted) return;
    setState(() => _selected = null);
    await _load();
  });

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 28,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                if (selected != null)
                  MacosTooltip(
                    message: 'Back to sessions',
                    child: _AgentPickerRow(
                      onPressed: _busy ? null : _returnToList,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Icon(
                            Icons.chevron_left,
                            size: 14,
                            color: _agentMuted,
                          ),
                          Text(
                            'Agents',
                            style: TextStyle(color: _agentMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (selected != null)
                  Container(
                    width: 1,
                    height: 16,
                    color: launcherBorder,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                Expanded(
                  child: selected == null
                      ? const SizedBox.shrink()
                      : Text(
                          selected.title,
                          style: MacosTheme.of(context).typography.headline,
                        ),
                ),
                if (selected == null)
                  _AgentIconButton(
                    tooltip: 'Refresh agents and sessions',
                    icon: _refreshing || (_busy && _catalog.isEmpty)
                        ? const ProgressCircle(radius: 6)
                        : const Icon(
                            Icons.refresh,
                            size: 15,
                            color: _agentMuted,
                          ),
                    onPressed: _busy || _refreshing ? null : _refresh,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 1, child: ColoredBox(color: launcherBorder)),
        if (selected != null)
          if (_error case final error?) SelectableText(error),
        if (selected != null)
          Expanded(
            child: _AgentConversationPane(
              key: ValueKey(selected.conversation.id),
              tab: selected,
            ),
          )
        else
          Expanded(child: _buildSessions(context)),
      ],
    );
  }

  Widget _buildSessions(BuildContext context) {
    final ready = _catalog.where(
      (agent) => agent.availability == rpc.Availability.READY,
    );
    final missing = _catalog.where(
      (agent) => agent.availability == rpc.Availability.MISSING,
    );
    return DefaultTextStyle.merge(
      style: const TextStyle(fontSize: 12),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
        children: [
          if (_error case final error?) SelectableText(error),
          if (ready.isNotEmpty) _heading(context, 'Installed'),
          for (final agent in ready) ...[
            _agentName(agent),
            if (_listingErrors[agent.id] case final error?)
              SelectableText(error),
            for (final item
                in _reported[agent.id] ?? const <rpc.AgentSessionInfo>[])
              _reportedRow(item),
            _sessionAction(
              label: 'New session',
              icon: Icons.add,
              muted: true,
              onPressed: _busy ? null : () => _create(agent),
            ),
            const SizedBox(height: 1, child: ColoredBox(color: launcherBorder)),
          ],
          if (missing.isNotEmpty) _heading(context, 'Available to install'),
          for (final agent in missing) ...[
            _installRow(agent),
            const SizedBox(height: 1, child: ColoredBox(color: launcherBorder)),
          ],
          if (!_busy && _error == null && ready.isEmpty && missing.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('No coding agents are available on this host.'),
            ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      title,
      style: MacosTheme.of(context).typography.caption1
          .copyWith(color: _agentMuted, fontSize: 12),
    ),
  );

  Widget _agentName(rpc.Agent agent, {bool muted = false, Widget? action}) {
    final color = muted ? _agentMuted : _agentForeground;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        spacing: 8,
        children: [
          _AgentLogo(id: agent.id, name: agent.name, color: color),
          Expanded(
            child: Text(
              agent.name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }

  Widget _installRow(rpc.Agent agent) {
    final expanded = _expandedInstall.contains(agent.id);
    final instructionStyle = MacosTheme.of(context).typography.caption1
        .copyWith(color: _agentMuted, fontSize: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _agentName(
          agent,
          muted: true,
          action: Semantics(
            expanded: expanded,
            child: MacosIconButton(
              backgroundColor: const Color(0x00000000),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              boxConstraints: const BoxConstraints(minHeight: 18),
              onPressed: () => setState(() {
                if (expanded) {
                  _expandedInstall.remove(agent.id);
                } else {
                  _expandedInstall.add(agent.id);
                }
              }),
              icon: Text(
                'Install',
                style: instructionStyle.copyWith(
                  color: expanded ? _agentForeground : _agentMuted,
                  decoration: expanded ? TextDecoration.underline : null,
                ),
              ),
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 2, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [
                for (final instruction in agent.installInstructions)
                  SelectableText(instruction, style: instructionStyle),
                if (agent.setupUrl.isNotEmpty)
                  SelectableText(
                    agent.setupUrl,
                    style: instructionStyle.copyWith(
                      color: _agentForeground,
                      decoration: TextDecoration.underline,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _sessionMenu({
    required String title,
    required VoidCallback? onPressed,
    required List<AppContextMenuAction> actions,
    required List<Widget> children,
  }) => Builder(
    builder: (context) {
      void showMenu(Offset position) => showAppContextMenu(
        context,
        globalPosition: position,
        actions: actions,
      );

      return _ClickableAgentRow(
        onPressed: onPressed,
        onSecondaryTapDown: _busy
            ? null
            : (details) => showMenu(details.globalPosition),
        child: Row(
          children: [
            ...children,
            IgnorePointer(
              ignoring: _busy,
              child: MacosTooltip(
                message: 'Manage $title',
                child: IconTheme(
                  data: const IconThemeData(color: _agentMuted),
                  child: ContextMenuButton(onPressedAt: showMenu),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _sessionAction({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    bool muted = false,
  }) => LayoutBuilder(
    builder: (context, constraints) => MacosIconButton(
      backgroundColor: const Color(0x00000000),
      disabledColor: const Color(0x00000000),
      padding: const EdgeInsets.fromLTRB(26, 3, 4, 3),
      boxConstraints: const BoxConstraints(minHeight: 26),
      onPressed: onPressed,
      icon: SizedBox(
        width: (constraints.maxWidth - 30).clamp(0.0, double.infinity),
        child: _sessionLabel(label, icon, muted: muted),
      ),
    ),
  );

  Widget _sessionLabel(String label, IconData icon, {bool muted = false}) =>
      Row(
        spacing: 8,
        children: [
          Icon(icon, size: 15, color: _agentMuted),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: muted ? _agentMuted : _agentForeground,
              ),
            ),
          ),
        ],
      );
}

class _ClickableAgentRow extends StatefulWidget {
  const _ClickableAgentRow({
    required this.onPressed,
    required this.onSecondaryTapDown,
    required this.child,
  });

  final VoidCallback? onPressed;
  final GestureTapDownCallback? onSecondaryTapDown;
  final Widget child;

  @override
  State<_ClickableAgentRow> createState() => _ClickableAgentRowState();
}

class _ClickableAgentRowState extends State<_ClickableAgentRow> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: widget.onPressed != null,
    mouseCursor: widget.onPressed == null
        ? MouseCursor.defer
        : SystemMouseCursors.click,
    onShowHoverHighlight: (value) => setState(() => _hover = value),
    onShowFocusHighlight: (value) => setState(() => _focus = value),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) => widget.onPressed?.call(),
      ),
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onPressed,
      onSecondaryTapDown: widget.onSecondaryTapDown,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: widget.onPressed != null && (_hover || _focus)
              ? launcherSidebar
              : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: widget.child,
      ),
    ),
  );
}
