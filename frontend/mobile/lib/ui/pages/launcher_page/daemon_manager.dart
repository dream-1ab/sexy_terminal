import 'package:flutter/material.dart';
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;
import 'package:sexy_terminal/daemon/ssh_setup.dart' show DaemonIssue;
import 'package:sexy_terminal/state/app_state.dart';

import 'launcher_widgets.dart';

class DaemonManager extends StatefulWidget {
  const DaemonManager({required this.state, required this.group});

  final AppState state;
  final ConnectionGroup group;

  @override
  State<DaemonManager> createState() => _DaemonManagerState();
}

class _DaemonManagerState extends State<DaemonManager> {
  late final _command = TextEditingController(
    text: widget.group.profile.executable,
  );
  String? _message;
  bool _busy = false;
  late Future<rpc.DaemonLifecycleStatus>? _lifecycle = widget.group.connected
      ? readDaemonLifecycle(widget.group)
      : null;

  Future<void> _changeInstallation({required bool uninstall}) async {
    final group = widget.group;
    if (uninstall) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Uninstall daemon on ${group.profile.label}?'),
          content: const Text(
            'This disables login startup and stops active terminal sessions. '
            'Workspace files and daemon binaries are kept.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Uninstall'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    if (_busy || !group.connected) return;
    await _run(() async {
      final status = uninstall
          ? await widget.state.uninstallDaemon(group)
          : await group.connection!.client.installDaemon(
              rpc.DaemonInstallRequest(),
              options: CallOptions(timeout: const Duration(seconds: 30)),
            );
      if (mounted) {
        setState(() {
          _lifecycle = Future.value(status);
        });
      }
    });
  }

  void _refreshLifecycle() {
    final pending = widget.group.connected
        ? readDaemonLifecycle(widget.group)
        : null;
    setState(() {
      _lifecycle = pending;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _message = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _command.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final daemon = group.lastDaemonStatus;
    final dirty = _command.text.trim() != group.profile.executable;
    final canControl = !_busy && !dirty && !group.loading && group.enabled;
    const divider = Divider(height: 1, color: Color(0x14ffffff));
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  'Manage daemon',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                trailing: IconButton(
                  tooltip: 'Close',
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
              divider,
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: mobileHostIcon(group, size: 32),
                      title: Text(group.profile.label),
                      subtitle: Text(
                        [
                          group.statusLabel,
                          ?group.daemonVersionLabel,
                        ].join(' · '),
                      ),
                    ),
                    if (daemon != null && daemon.executable.isNotEmpty)
                      SelectableText(
                        '${group.connected ? 'Active binary' : 'Last reported binary'}: ${daemon.executable}',
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _command,
                      enabled: !_busy,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Configured binary or command',
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (dirty)
                      const Text(
                        'Save the command before starting or restarting.',
                      ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(
                              () => _command.text = 'sexy_terminald',
                            ),
                      child: const Text('Use default command'),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (group.daemonStopped)
                          FilledButton.tonal(
                            onPressed: canControl
                                ? () => _run(() async {
                                    await widget.state.startDaemon(group);
                                    if (mounted) _refreshLifecycle();
                                    if (group.error case final error?)
                                      throw StateError(error);
                                  })
                                : null,
                            child: const Text('Start'),
                          )
                        else ...[
                          FilledButton.tonal(
                            onPressed: canControl
                                ? () => _run(() async {
                                    await widget.state.restartDaemon(
                                      group,
                                      (message) {
                                        if (mounted)
                                          setState(() => _message = message);
                                      },
                                      force:
                                          group.daemonIssue ==
                                          DaemonIssue.unresponsive,
                                    );
                                    if (mounted) _refreshLifecycle();
                                    if (group.error case final error?)
                                      throw StateError(error);
                                    if (mounted)
                                      setState(() => _message = null);
                                  })
                                : null,
                            child: Text(
                              group.daemonIssue == DaemonIssue.unresponsive
                                  ? 'Force restart'
                                  : 'Restart',
                            ),
                          ),
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.error,
                            ),
                            onPressed: canControl && group.connected
                                ? () => _run(() async {
                                    await widget.state.stopDaemon(group);
                                    if (mounted) _refreshLifecycle();
                                  })
                                : null,
                            child: const Text('Stop'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Daemon installation',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    FutureBuilder<rpc.DaemonLifecycleStatus>(
                      future: _lifecycle,
                      builder: (context, snapshot) {
                        final status = snapshot.data;
                        final canManage = canControl && group.connected;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                FilledButton.tonal(
                                  onPressed: canManage
                                      ? () => _changeInstallation(
                                          uninstall: false,
                                        )
                                      : null,
                                  child: Text(
                                    status?.startupRegistered == true
                                        ? 'Reinstall daemon'
                                        : 'Install daemon',
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: canManage
                                      ? () =>
                                            _changeInstallation(uninstall: true)
                                      : null,
                                  child: const Text('Uninstall daemon…'),
                                ),
                                TextButton(
                                  onPressed: canManage
                                      ? _refreshLifecycle
                                      : null,
                                  child: const Text('Refresh status'),
                                ),
                              ],
                            ),
                            if (snapshot.connectionState ==
                                ConnectionState.waiting)
                              const Text('Checking daemon status…')
                            else if (snapshot.hasError)
                              SelectableText(
                                'Could not read status: ${snapshot.error}',
                              )
                            else if (status != null) ...[
                              for (final (label, value)
                                  in daemonLifecycleFields(status))
                                if (value.isNotEmpty)
                                  SelectableText('$label: $value'),
                            ] else
                              const Text(
                                'Connect to the daemon to view its installation.',
                              ),
                          ],
                        );
                      },
                    ),
                    if (_busy) const LinearProgressIndicator(),
                    if (_message case final message?) SelectableText(message),
                  ],
                ),
              ),
              divider,
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed:
                            !_busy && dirty && _command.text.trim().isNotEmpty
                            ? () => _run(() async {
                                await widget.state.saveDaemonCommand(
                                  group,
                                  _command.text.trim(),
                                );
                                if (mounted)
                                  setState(() => _message = 'Command saved.');
                              })
                            : null,
                        child: const Text('Save command'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<rpc.DaemonLifecycleStatus> readDaemonLifecycle(ConnectionGroup group) =>
    group.connection!.client.getDaemonLifecycleStatus(
      rpc.Empty(),
      options: CallOptions(timeout: const Duration(seconds: 20)),
    );

List<(String, String)> daemonLifecycleFields(
  rpc.DaemonLifecycleStatus status,
) => [
  ('Installed version', status.installed ? status.installedVersion : 'None'),
  ('Running version', status.running ? status.runningVersion : 'Stopped'),
  ('Login startup', status.startupRegistered ? 'Enabled' : 'Disabled'),
  ('Startup mechanism', status.startupMechanism),
  if (status.installed) ('Installed executable', status.installedExecutable),
  if (status.running) ('Running executable', status.runningExecutable),
  ('Workspace config', status.workspaceConfig),
  ('Log file', status.logPath),
];
