import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, LogicalKeyboardKey;
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:grpc/grpc.dart' show CallOptions, GrpcError, StatusCode;
import 'package:flutter/widgets.dart';
import 'package:macos_ui/macos_ui.dart';
import 'package:material_ui/material_ui.dart'
    show
        ColorScheme,
        Icons,
        LinearProgressIndicator,
        SelectableText,
        SelectionArea,
        Theme,
        ThemeData;

import '../../../../../daemon/connection.dart';
import '../../../../../daemon/generated/acp.pbgrpc.dart' as rpc;
import '../../../../widgets/app_context_menu.dart';
import '../../../../widgets/launcher_controls.dart';
import '../../workspace_tab.dart';

part 'agent_conversation_pane.dart';
part 'agent_elicitation_form.dart';
part 'agent_session_controls.dart';
part 'agent_session_list.dart';

final _agentCallOptions = CallOptions(timeout: const Duration(seconds: 30));

Future<rpc.Conversation?> _createAgentSession(
  BuildContext context,
  rpc.AgentConversationsClient client,
  rpc.Agent agent,
) async {
  final request = await showMacosSheet<rpc.CreateConversationRequest>(
    context: context,
    builder: (_) => _AgentSetupDialog(agent: agent),
  );
  if (request == null || !context.mounted) return null;
  return client.createConversation(request, options: _agentCallOptions);
}

class _AgentSetupDialog extends StatefulWidget {
  const _AgentSetupDialog({required this.agent});

  final rpc.Agent agent;

  @override
  State<_AgentSetupDialog> createState() => _AgentSetupDialogState();
}

class _AgentSetupDialogState extends State<_AgentSetupDialog> {
  final _directory = TextEditingController();

  @override
  void dispose() {
    _directory.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    return Center(
      child: MacosSheet(
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 440,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  'New session',
                  style: MacosTheme.of(context).typography.headline,
                ),
                const Text('Working directory on the daemon host'),
                MacosTextField(
                  controller: _directory,
                  placeholder: '/absolute/path',
                  placeholderStyle: const TextStyle(color: _agentMuted),
                ),
                const Text(
                  'Leave blank to use the daemon user’s home directory.',
                  style: TextStyle(color: _agentMuted, fontSize: 11),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 8,
                  children: [
                    PushButton(
                      controlSize: ControlSize.regular,
                      secondary: true,
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    PushButton(
                      controlSize: ControlSize.regular,
                      onPressed: () {
                        final path = _directory.text.trim();
                        Navigator.pop(
                          context,
                          rpc.CreateConversationRequest(
                            agentId: agent.id,
                            absolutePath: path.isEmpty ? null : path,
                            home: path.isEmpty ? rpc.HomeDirectory() : null,
                          ),
                        );
                      },
                      child: const Text('Start session'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CodingAgentTab extends WorkspaceTab {
  CodingAgentTab(
    this.workspace, {
    required this.entryId,
    required this.reportError,
  });

  static const panelPrefix = 'coding-agents:';
  final String entryId;
  final ValueChanged<String> reportError;
  Future<rpc.WorkspaceAgent>? _pendingSave;
  bool _closing = false;

  final DaemonWorkspace workspace;

  @override
  String get id => '$panelPrefix$entryId';
  @override
  String get title => 'Coding Agents';
  @override
  IconData get icon => Icons.chat_outlined;

  @override
  Widget buildContent(BuildContext context) => DefaultTextStyle.merge(
    style: MacosTheme.of(context).typography.body
        .copyWith(color: _agentForeground),
    child: _AgentSessionList(tab: this),
  );

  Future<void> save(rpc.AgentSessionRef session) async {
    if (_closing) return;
    final pending = workspace.connection.agents.setWorkspaceAgent(
      rpc.SetWorkspaceAgentRequest(
        workspace: workspace.name,
        id: entryId,
        agentId: session.agentId,
        sessionId: session.sessionId,
      ),
      options: _agentCallOptions,
    );
    _pendingSave = pending;
    try {
      await pending;
    } finally {
      _pendingSave = null;
    }
  }

  Future<void> clearSession() async {
    try {
      await workspace.connection.agents.removeWorkspaceAgent(
        rpc.WorkspaceAgentRef(id: entryId),
        options: _agentCallOptions,
      );
    } on GrpcError catch (error) {
      if (error.code != StatusCode.notFound) rethrow;
    }
  }

  @override
  void close(BuildContext context, VoidCallback remove) {
    if (_closing) return;
    _closing = true;
    unawaited(_close(remove));
  }

  Future<void> _close(VoidCallback remove) async {
    try {
      try {
        await _pendingSave;
      } on GrpcError {
        // Still remove the reference if the save completed on the daemon.
      }
      await clearSession();
      remove();
    } catch (error) {
      _closing = false;
      reportError('Could not close the coding agent tab: $error');
    }
  }
}

class _AgentChatSession {
  _AgentChatSession(
    this.reference,
    this.title,
    this.agentName,
    this.client,
    this.conversation,
  );

  final rpc.AgentSessionRef reference;
  final String title;
  final String agentName;
  final rpc.AgentConversationsClient client;
  final rpc.Conversation conversation;
}

const _agentForeground = Color(0xfff1f1f1);
const _agentMuted = Color(0xffb8c0cc);

const _agentComposer = Color(0xff262626);
const _agentPicker = Color(0xff2b2b2b);

class _AgentLogo extends StatelessWidget {
  const _AgentLogo({required this.id, required this.name, required this.color});

  final String id;
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 18,
    child: Image.asset(
      'assets/agent_registry/png/${id == 'codex' ? 'codex-acp' : id}.png',
      fit: BoxFit.contain,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      errorBuilder: (_, _, _) => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: launcherBorder,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    ),
  );
}

class _AgentIconButton extends StatelessWidget {
  const _AgentIconButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.prominent = false,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget icon;
  final bool prominent;

  @override
  Widget build(BuildContext context) => MacosTooltip(
    message: tooltip,
    child: MacosIconButton(
      semanticLabel: tooltip,
      backgroundColor: prominent ? MacosTheme.of(context).primaryColor : null,
      boxConstraints: const BoxConstraints.tightFor(width: 28, height: 26),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      icon: icon,
    ),
  );
}
