import 'package:material_ui/material_ui.dart' show SelectableText;
import 'package:flutter/widgets.dart';
import 'package:flutter/cupertino.dart' show CupertinoButton, CupertinoIcons;
import 'package:macos_ui/macos_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../daemon/connection.dart';
import '../../daemon/ssh_setup.dart';
import '../components/app_context_menu.dart';
import '../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../components/form_text_field.dart';
import 'connection_details.dart';

import 'package:grpc/grpc.dart' show CallOptions;

class ConnectionList extends StatefulWidget {
  const ConnectionList({super.key, required this.onOpen});
  final ValueChanged<DaemonWorkspace> onOpen;

  @override
  State<ConnectionList> createState() => _ConnectionListState();
}

class _ConnectionListState extends State<ConnectionList> {
  final _busy = <ConnectionGroup>{};

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Workspaces',
                style: MacosTheme.of(context).typography.title2,
              ),
            ),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: () => _add(context, state),
              child: const Text('Add connection'),
            ),
          ],
        ),
        for (final group in state.connections) ...[
          const SizedBox(height: 24),
          DecoratedBox(
            decoration: BoxDecoration(
              color: MacosTheme.of(context).canvasColor,
              border: Border.all(color: MacosTheme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text:
                                    '${group.profile.label} · ${group.profile.remote ? 'SSH' : 'Local'}',
                              ),
                              TextSpan(
                                text: ' (${group.statusLabel})',
                                style: MacosTheme.of(context)
                                    .typography
                                    .caption1,
                              ),
                            ],
                          ),
                          style: MacosTheme.of(context).typography.headline,
                        ),
                      ),
                      const SizedBox(width: 12),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        foregroundColor: MacosTheme.of(context).primaryColor,
                        onPressed: group.loading || _busy.contains(group)
                            ? null
                            : () => _connectionAction(context, state, group),
                        child: Text(
                          switch (group.daemonIssue) {
                            DaemonIssue.missing => 'Install daemon…',
                            DaemonIssue.versionMismatch => 'Update daemon…',
                            DaemonIssue.sshFailed => 'Edit connection',
                            DaemonIssue.runningVersionMismatch =>
                              'Restart daemon…',
                            DaemonIssue.unresponsive
                                when group.profile.remote =>
                              'Recover daemon…',
                            _ =>
                              group.error != null || group.connection == null
                                  ? 'Retry'
                                  : 'Refresh',
                          },
                          style: TextStyle(
                            fontSize: MacosTheme.of(context)
                                .typography
                                .caption1
                                .fontSize,
                          ),
                        ),
                      ),
                      if (!group.loading && !_busy.contains(group))
                        ContextMenuButton(
                          onPressedAt: (position) => showAppContextMenu(
                            context,
                            globalPosition: position,
                            actions: [
                              AppContextMenuAction(
                                label: 'Connection details',
                                onSelected: () =>
                                    showConnectionDetails(context, group),
                              ),
                              AppContextMenuAction(
                                label: 'Edit connection',
                                onSelected: () =>
                                    _add(context, state, group: group),
                              ),
                              AppContextMenuAction(
                                label: 'Delete connection',
                                onSelected: () =>
                                    _deleteConnection(state, group),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (group.lastDaemonStatus case final status?)
                    Text(
                      [
                        if (status.operatingSystem.isNotEmpty)
                          status.operatingSystem,
                        if (status.architecture.isNotEmpty) status.architecture,
                        if (group.daemonVersionLabel case final version?)
                          version,
                      ].join(' · '),
                      style: MacosTheme.of(context).typography.caption1,
                    ),
                  if (group.error case final error?) SelectableText(error),
                  if (group.profile.forwards.isNotEmpty)
                    ValueListenableBuilder<PortForwardingStatus>(
                      valueListenable:
                          group.connection?.forwardingStatus ??
                          const AlwaysStoppedAnimation(
                            PortForwardingStatus.disconnected,
                          ),
                      builder: (context, status, _) => Text(switch (status) {
                        PortForwardingStatus.disconnected =>
                          'Port forwarding disconnected',
                        PortForwardingStatus.connecting =>
                          'Connecting port forwards…',
                        PortForwardingStatus.retrying =>
                          'Port forwarding dropped. Retrying…',
                        PortForwardingStatus.active => 'Port forwarding active',
                      }, style: MacosTheme.of(context).typography.caption1),
                    ),
                  if (_available(group) &&
                      group.listing?.workspaces.isEmpty == true)
                    const Text('No workspaces yet.'),
                  for (final (index, workspace)
                      in group.workspaces.indexed) ...[
                    if (index > 0)
                      SizedBox(
                        height: 1,
                        width: double.infinity,
                        child: ColoredBox(color: const Color(0xff4c4c4c)),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: MacosListTile(
                              leading: const MacosIcon(
                                CupertinoIcons.square_stack,
                                size: 19,
                              ),
                              title: Text(workspace.name),
                              subtitle: Text(
                                '${workspace.sessions.where((session) => session.running).length}/${workspace.sessions.length} running',
                              ),
                              mouseCursor: _available(group)
                                  ? SystemMouseCursors.click
                                  : MouseCursor.defer,
                              onClick: _available(group)
                                  ? () => _open(state, group, workspace.name)
                                  : null,
                            ),
                          ),
                          if (_available(group))
                            ContextMenuButton(
                              onPressedAt: (position) => showAppContextMenu(
                                context,
                                globalPosition: position,
                                actions: [
                                  AppContextMenuAction(
                                    label: 'Rename',
                                    onSelected: () => _manage(
                                      state,
                                      group,
                                      workspace: workspace,
                                    ),
                                  ),
                                  AppContextMenuAction(
                                    label: 'Delete',
                                    onSelected: () => _manage(
                                      state,
                                      group,
                                      workspace: workspace,
                                      delete: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: MacosTheme.of(context).primaryColor,
                    onPressed: _available(group)
                        ? () => _manage(state, group)
                        : null,
                    minimumSize: const Size(0, 28),
                    child: Text(
                      'New workspace',
                      style: TextStyle(
                        fontSize: MacosTheme.of(context)
                            .typography
                            .subheadline
                            .fontSize,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _open(AppState state, ConnectionGroup group, String name) async {
    await state.refresh(group);
    if (!mounted || !_available(group)) return;
    final workspace = group.workspaces
        .where((item) => item.name == name)
        .firstOrNull;
    if (workspace != null) widget.onOpen(workspace);
  }

  bool _available(ConnectionGroup group) =>
      group.connected && !_busy.contains(group);

  Future<void> _manage(
    AppState state,
    ConnectionGroup group, {
    DaemonWorkspace? workspace,
    bool delete = false,
  }) async {
    if (!_busy.add(group)) return;
    setState(() {});
    try {
      if (workspace != null &&
          state.activatedWorkspaceIds.contains(workspace.id)) {
        throw StateError('Close the workspace window before changing it.');
      }
      final client = group.connection!.client;
      final options = CallOptions(timeout: const Duration(seconds: 10));
      if (delete) {
        final confirmed = await showMacosAlertDialog<bool>(
          context: context,
          builder: (context) => MacosAlertDialog(
            appIcon: const MacosIcon(CupertinoIcons.trash, size: 40),
            title: Text('Delete ${workspace!.name}?'),
            message: const Text(
              'This will stop all its terminal sessions and remove their saved profiles.',
            ),
            secondaryButton: PushButton(
              controlSize: ControlSize.large,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            primaryButton: PushButton(
              controlSize: ControlSize.large,
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ),
        );
        if (confirmed != true || !mounted) return;
        await client.deleteWorkspace(
          rpc.WorkspaceRef(name: workspace!.name),
          options: options,
        );
      } else {
        final result = await showMacosSheet<String>(
          context: context,
          builder: (context) =>
              _WorkspaceNameSheet(initialName: workspace?.name),
        );
        if (result == null || result.isEmpty || !mounted) return;
        if (workspace == null) {
          await client.createWorkspace(
            rpc.WorkspaceRef(name: result),
            options: options,
          );
        } else {
          await client.renameWorkspace(
            rpc.RenameWorkspaceRequest(name: workspace.name, newName: result),
            options: options,
          );
          if (state.dockLayout(workspace.id) case final layout?) {
            state.saveDockLayout(
              DaemonWorkspace(workspace.connection, result, []).id,
              layout,
            );
            if (workspace.name != result)
              state.saveDockLayout(workspace.id, null);
          }
        }
      }
      await state.refresh(group);
    } catch (error) {
      if (mounted) {
        await showMacosAlertDialog<void>(
          context: context,
          builder: (context) => MacosAlertDialog(
            appIcon: const MacosIcon(
              CupertinoIcons.exclamationmark_triangle,
              size: 40,
            ),
            title: const Text('Workspace change failed'),
            message: SelectableText('$error'),
            primaryButton: PushButton(
              controlSize: ControlSize.large,
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
        );
      }
    } finally {
      _busy.remove(group);
      if (mounted) setState(() {});
    }
  }

  Future<void> _deleteConnection(AppState state, ConnectionGroup group) async {
    final confirmed = await showMacosAlertDialog<bool>(
      context: context,
      builder: (context) => MacosAlertDialog(
        appIcon: const MacosIcon(CupertinoIcons.trash, size: 36),
        title: Text('Delete ${group.profile.label}?'),
        message: const Text(
          'This removes the saved connection from the launcher. Its workspaces and sessions stay on the server.',
        ),
        secondaryButton: PushButton(
          controlSize: ControlSize.large,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        primaryButton: PushButton(
          controlSize: ControlSize.large,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await state.removeConnection(group);
    } catch (error) {
      if (!mounted) return;
      await showMacosAlertDialog<void>(
        context: context,
        builder: (context) => MacosAlertDialog(
          appIcon: const MacosIcon(
            CupertinoIcons.exclamationmark_triangle,
            size: 36,
          ),
          title: const Text('Could not delete connection'),
          message: SelectableText('$error'),
          primaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ),
      );
    }
  }

  Future<void> _connectionAction(
    BuildContext context,
    AppState state,
    ConnectionGroup group,
  ) async {
    switch (group.daemonIssue) {
      case DaemonIssue.missing:
      case DaemonIssue.versionMismatch:
      case DaemonIssue.sshFailed:
        await _add(context, state, group: group);
      case DaemonIssue.runningVersionMismatch:
      case DaemonIssue.unresponsive when group.profile.remote:
        final force = group.daemonIssue == DaemonIssue.unresponsive;
        if (!await _confirmRestart(context, group, force: force) ||
            !context.mounted)
          return;
        try {
          await state.restartDaemon(group, (_) {}, force: force);
        } catch (error) {
          if (!context.mounted) return;
          await showMacosAlertDialog<void>(
            context: context,
            builder: (context) => MacosAlertDialog(
              appIcon: const MacosIcon(
                CupertinoIcons.exclamationmark_triangle,
                size: 36,
              ),
              title: const Text('Daemon recovery failed'),
              message: SelectableText('$error'),
              primaryButton: PushButton(
                controlSize: ControlSize.large,
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          );
        }
      default:
        await state.refresh(group);
    }
  }

  Future<bool> _confirmRestart(
    BuildContext context,
    ConnectionGroup group, {
    bool force = false,
  }) async =>
      await showMacosAlertDialog<bool>(
        context: context,
        builder: (context) => MacosAlertDialog(
          appIcon: const MacosIcon(CupertinoIcons.arrow_clockwise, size: 36),
          title: Text('Restart daemon on ${group.profile.label}?'),
          message: Text(
            force
                ? 'Recovery terminates the verified daemon process and starts it again with the same config. Active terminal sessions can be lost.'
                : 'Restarting stops all active terminal sessions on this server.',
          ),
          secondaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          primaryButton: PushButton(
            controlSize: ControlSize.large,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restart'),
          ),
        ),
      ) ??
      false;

  Future<void> _add(
    BuildContext context,
    AppState state, {
    ConnectionGroup? group,
  }) async {
    final existing = group?.profile;
    final label = TextEditingController(text: existing?.label);
    final path = TextEditingController(text: existing?.executable);
    final host = TextEditingController(text: existing?.host);
    final username = TextEditingController(text: existing?.username);
    final port = TextEditingController(text: existing?.port?.toString());
    final forwards = [
      for (final rule in existing?.forwards ?? <SshForward>[])
        _ForwardFields(rule),
    ];
    final removedForwards = <_ForwardFields>[];
    try {
      var remote = existing?.remote ?? false;
      var compressSsh = existing?.compressSsh ?? true;
      String? error;
      String? progress;
      await showMacosSheet<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => MacosSheet(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(group == null ? 'Add connection' : 'Edit connection'),
                  if (group != null)
                    ListenableBuilder(
                      listenable: state,
                      builder: (context, _) {
                        final version =
                            group.daemonVersionLabel ??
                            'Daemon version unavailable';
                        return Text(
                          '${group.statusLabel} · $version',
                          style: MacosTheme.of(context).typography.caption1,
                        );
                      },
                    ),
                  if (group != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PushButton(
                        controlSize: ControlSize.small,
                        onPressed: progress == null
                            ? () => showConnectionDetails(context, group)
                            : null,
                        child: const Text('Connection details'),
                      ),
                    ),
                  MacosPopupButton<bool>(
                    value: remote,
                    items: const [
                      MacosPopupMenuItem(
                        value: false,
                        child: Text('Localhost'),
                      ),
                      MacosPopupMenuItem(value: true, child: Text('SSH')),
                    ],
                    onChanged: progress == null
                        ? (value) => setState(() => remote = value ?? false)
                        : null,
                  ),
                  FormTextField(
                    controller: label,
                    enabled: progress == null,
                    placeholder: 'Connection label',
                  ),
                  FormTextField(
                    controller: path,
                    placeholder: 'Daemon executable path (optional)',
                    enabled: progress == null,
                  ),
                  if (remote) ...[
                    FormTextField(
                      controller: host,
                      enabled: progress == null,
                      placeholder: 'SSH host or alias',
                    ),
                    FormTextField(
                      controller: username,
                      enabled: progress == null,
                      placeholder: 'SSH username (optional)',
                    ),
                    FormTextField(
                      controller: port,
                      placeholder: 'SSH port (optional)',
                      enabled: progress == null,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Set up SSH public-key authentication before connecting. '
                      'Password authentication is unsupported. If your key has '
                      'a passphrase, load it into ssh-agent first.',
                      style: MacosTheme.of(context).typography.caption1,
                    ),
                    Row(
                      children: [
                        const Expanded(child: Text('SSH compression')),
                        MacosSwitch(
                          value: compressSsh,
                          onChanged: progress == null
                              ? (value) => setState(() => compressSsh = value)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Port forwarding'),
                    Text(
                      'Local -L listens on this Mac and connects to the SSH host. Remote -R listens on the SSH host and connects back to this Mac.',
                      style: MacosTheme.of(context).typography.caption1,
                    ),
                    const SizedBox(height: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: forwards.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) => _ForwardEditor(
                          rule: forwards[index],
                          enabled: progress == null,
                          onDirectionChanged: (value) => setState(() {
                            forwards[index].remote = value;
                          }),
                          onRemove: () => setState(
                            () => removedForwards.add(forwards.removeAt(index)),
                          ),
                        ),
                      ),
                    ),
                    PushButton(
                      controlSize: ControlSize.small,
                      onPressed: progress == null
                          ? () => setState(() => forwards.add(_ForwardFields()))
                          : null,
                      child: const Text('Add forward'),
                    ),
                  ],
                  if (progress != null) Text(progress!),
                  if (error != null) SelectableText(error!),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (group != null) ...[
                        PushButton(
                          controlSize: ControlSize.regular,
                          onPressed: progress != null
                              ? null
                              : () async {
                                  if (!await _confirmRestart(context, group) ||
                                      !context.mounted)
                                    return;
                                  setState(() {
                                    progress = 'Restarting daemon…';
                                    error = null;
                                  });
                                  try {
                                    await state.restartDaemon(group, (message) {
                                      if (context.mounted)
                                        setState(() => progress = message);
                                    });
                                    if (context.mounted) {
                                      setState(() {
                                        progress = null;
                                        error = group.error;
                                      });
                                    }
                                  } catch (failure) {
                                    if (context.mounted)
                                      setState(() {
                                        progress = null;
                                        error = '$failure';
                                      });
                                  }
                                },
                          child: const Text('Restart daemon'),
                        ),
                        const Spacer(),
                      ],

                      PushButton(
                        controlSize: ControlSize.regular,
                        onPressed: progress != null
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      PushButton(
                        controlSize: ControlSize.regular,
                        onPressed: progress != null
                            ? null
                            : () async {
                                final number = int.tryParse(port.text.trim());
                                if (label.text.trim().isEmpty ||
                                    state.connections.any(
                                      (item) =>
                                          item != group &&
                                          item.profile.label ==
                                              label.text.trim(),
                                    ) ||
                                    (remote &&
                                        (host.text.trim().isEmpty ||
                                            host.text.trim().startsWith('-') ||
                                            RegExp(r'[@\s]')
                                                .hasMatch(host.text.trim()) ||
                                            RegExp(
                                              r'[@\s]',
                                            ).hasMatch(username.text.trim()) ||
                                            (port.text.trim().isNotEmpty &&
                                                (number == null ||
                                                    number < 1 ||
                                                    number > 65535))))) {
                                  setState(
                                    () => error = 'Enter a unique label and valid SSH settings.',
                                  );
                                  return;
                                }
                                final rules = <SshForward>[];
                                try {
                                  if (remote) {
                                    final listeners = <(bool, int)>{};
                                    for (final fields in forwards) {
                                      final rule = fields.toRule();
                                      if (!listeners.add((
                                        rule.remote,
                                        rule.listenPort,
                                      ))) {
                                        throw const FormatException(
                                          'Each listen port must be unique within its forwarding direction.',
                                        );
                                      }
                                      rules.add(rule);
                                    }
                                  }
                                } on FormatException catch (failure) {
                                  setState(() => error = failure.message);
                                  return;
                                }
                                final profile = ConnectionProfile(
                                  label.text.trim(),
                                  path.text.trim().isEmpty
                                      ? 'sexy_terminald'
                                      : path.text.trim(),
                                  host: remote ? host.text.trim() : '',
                                  username: remote ? username.text.trim() : '',
                                  port: remote ? number : null,
                                  compressSsh: compressSsh,
                                  forwards: rules,
                                );
                                setState(() {
                                  progress = 'Connecting…';
                                  error = null;
                                });
                                try {
                                  await state.addConnection(
                                    profile,
                                    replacing: group,
                                    confirmUpload: (installed) async {
                                      if (!context.mounted) return false;
                                      return await showMacosAlertDialog<bool>(
                                            context: context,
                                            builder: (dialogContext) =>
                                                MacosAlertDialog(
                                                  appIcon: const MacosIcon(
                                                    CupertinoIcons
                                                        .arrow_up_circle,
                                                    size: 36,
                                                  ),
                                                  title: const Text(
                                                    'Upload terminal daemon?',
                                                  ),
                                                  message: Text(
                                                    installed == null
                                                        ? 'Upload the matching daemon build to ${profile.sshTarget} and start it? If a daemon is running, it will be restarted and its active terminals will stop.'
                                                        : 'The remote executable reports $installed. Upload a compatible build and restart the daemon? Restarting stops active terminals.',
                                                  ),
                                                  secondaryButton: PushButton(
                                                    controlSize:
                                                        ControlSize.large,
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                          dialogContext,
                                                          false,
                                                        ),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  primaryButton: PushButton(
                                                    controlSize:
                                                        ControlSize.large,
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                          dialogContext,
                                                          true,
                                                        ),
                                                    child: const Text(
                                                      'Upload and activate',
                                                    ),
                                                  ),
                                                ),
                                          ) ??
                                          false;
                                    },
                                    onProgress: (message) {
                                      if (context.mounted)
                                        setState(() => progress = message);
                                    },
                                  );
                                  if (context.mounted) Navigator.pop(context);
                                } catch (failure) {
                                  if (context.mounted)
                                    setState(() {
                                      progress = null;
                                      error = '$failure';
                                    });
                                }
                              },
                        child: const Text('Connect'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } finally {
      for (final rule in [...forwards, ...removedForwards]) {
        rule.dispose();
      }
      for (final controller in [label, path, host, username, port]) {
        controller.dispose();
      }
    }
  }
}

class _ForwardEditor extends StatelessWidget {
  const _ForwardEditor({
    required this.rule,
    required this.enabled,
    required this.onDirectionChanged,
    required this.onRemove,
  });
  final _ForwardFields rule;
  final bool enabled;
  final ValueChanged<bool> onDirectionChanged;
  final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: MacosTheme.of(context).canvasColor,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(
            child: FormTextField(
              controller: rule.leftHost,
              placeholder: rule.remote ? 'Remote host' : 'Local host',
              enabled: enabled,
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 58,
            child: FormTextField(
              controller: rule.leftPort,
              placeholder: 'Port',
              enabled: enabled,
            ),
          ),
          MacosPopupButton<bool>(
            value: rule.remote,
            items: const [
              MacosPopupMenuItem(value: false, child: Text('Local -L →')),
              MacosPopupMenuItem(value: true, child: Text('Remote -R ←')),
            ],
            onChanged: enabled
                ? (value) => onDirectionChanged(value ?? false)
                : null,
          ),
          Expanded(
            child: FormTextField(
              controller: rule.rightHost,
              placeholder: rule.remote ? 'Local host' : 'Remote host',
              enabled: enabled,
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 58,
            child: FormTextField(
              controller: rule.rightPort,
              placeholder: 'Port',
              enabled: enabled,
            ),
          ),
          MacosIconButton(
            icon: const MacosIcon(CupertinoIcons.xmark_circle, size: 16),
            onPressed: enabled ? onRemove : null,
          ),
        ],
      ),
    ),
  );
}

class _ForwardFields {
  _ForwardFields([SshForward? rule])
    : remote = rule?.remote ?? false,
      leftHost = TextEditingController(text: '127.0.0.1'),
      leftPort = TextEditingController(text: rule?.listenPort.toString()),
      rightHost = TextEditingController(text: rule?.host ?? '127.0.0.1'),
      rightPort = TextEditingController(text: rule?.port.toString());

  bool remote;
  final TextEditingController leftHost, leftPort, rightHost, rightPort;

  SshForward toRule() {
    final listenPort = int.tryParse(leftPort.text.trim());
    final destinationPort = int.tryParse(rightPort.text.trim());
    var destination = rightHost.text.trim();
    if (destination.startsWith('[') && destination.endsWith(']')) {
      destination = destination.substring(1, destination.length - 1);
    }
    if (listenPort == null ||
        listenPort < 1 ||
        listenPort > 65535 ||
        destinationPort == null ||
        destinationPort < 1 ||
        destinationPort > 65535 ||
        !RegExp(r'^[a-zA-Z0-9_.:%-]+$').hasMatch(destination)) {
      throw const FormatException(
        'Each forward needs ports from 1 to 65535 and a destination hostname or IP address.',
      );
    }
    return SshForward(remote, listenPort, destination, destinationPort);
  }

  void dispose() {
    leftHost.dispose();
    leftPort.dispose();
    rightHost.dispose();
    rightPort.dispose();
  }
}

class _WorkspaceNameSheet extends StatefulWidget {
  const _WorkspaceNameSheet({this.initialName});
  final String? initialName;

  @override
  State<_WorkspaceNameSheet> createState() => _WorkspaceNameSheetState();
}

class _WorkspaceNameSheetState extends State<_WorkspaceNameSheet> {
  late final _name = TextEditingController(text: widget.initialName);

  void _save() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MacosSheet(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.initialName == null ? 'New workspace' : 'Rename workspace',
            style: MacosTheme.of(context).typography.headline,
          ),
          const SizedBox(height: 12),
          MacosTextField(
            controller: _name,
            placeholder: 'Workspace name',
            autofocus: true,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              PushButton(
                controlSize: ControlSize.regular,
                onPressed: _save,
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
