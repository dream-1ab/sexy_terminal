import 'package:flutter/widgets.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:macos_ui/macos_ui.dart';
import 'package:material_ui/material_ui.dart' show SelectableText;

import '../../../state/app_state.dart';
import '../../../daemon/connection.dart';
import '../../../daemon/generated/terminal.pbgrpc.dart' as rpc;
import '../../../daemon/ssh_setup.dart';
import '../../widgets/form_text_field.dart';
import '../../widgets/sectioned_dialog.dart';
import 'connection_details.dart';

Future<bool> confirmDaemonRestart(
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

Future<bool> _confirmUninstall(
  BuildContext context,
  ConnectionGroup group,
) async =>
    await showMacosAlertDialog<bool>(
      context: context,
      builder: (context) => MacosAlertDialog(
        appIcon: const MacosIcon(CupertinoIcons.trash, size: 36),
        title: Text('Uninstall daemon on ${group.profile.label}?'),
        message: const Text(
          'This removes login startup and stops all active terminal '
          'sessions on this host. Workspace files and daemon binaries are kept.',
        ),
        secondaryButton: PushButton(
          controlSize: ControlSize.large,
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        primaryButton: PushButton(
          controlSize: ControlSize.large,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Uninstall'),
        ),
      ),
    ) ??
    false;

({String host, int? port})? _sshTarget(
  TextEditingController host,
  TextEditingController username,
  TextEditingController port,
) {
  final name = host.text.trim();
  final user = username.text.trim();
  final number = int.tryParse(port.text.trim());
  final invalid = RegExp(r'[@\s]');
  if (name.isEmpty ||
      name.startsWith('-') ||
      invalid.hasMatch(name) ||
      invalid.hasMatch(user) ||
      (port.text.trim().isNotEmpty &&
          (number == null || number < 1 || number > 65535))) {
    return null;
  }
  return (host: user.isEmpty ? name : '$user@$name', port: number);
}

Future<void> showConnectionEditor(
  BuildContext context,
  AppState state, {
  ConnectionGroup? group,
  required ValueChanged<String> onSaved,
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
    // Read status when the Daemon tab is first shown.
    Future<rpc.DaemonLifecycleStatus>? daemonStatus;
    Future<rpc.DaemonLifecycleStatus> readStatus(ConnectionGroup target) =>
        target.connection!.client.getDaemonLifecycleStatus(
          rpc.Empty(),
          options: CallOptions(timeout: const Duration(seconds: 20)),
        );

    Future<void> changeInstallation(
      BuildContext context,
      StateSetter setState,
      ConnectionGroup target, {
      required bool uninstall,
    }) async {
      if (uninstall && !await _confirmUninstall(context, target)) return;
      if (!context.mounted || !target.connected || progress != null) return;
      setState(() {
        progress = uninstall ? 'Uninstalling daemon…' : 'Installing daemon…';
        error = null;
      });
      try {
        final status = uninstall
            ? await state.uninstallDaemon(target)
            : await target.connection!.client.installDaemon(
                rpc.DaemonInstallRequest(),
                options: CallOptions(timeout: const Duration(seconds: 30)),
              );
        if (context.mounted) {
          setState(() {
            daemonStatus = Future.value(status);
          });
        }
      } catch (failure) {
        if (context.mounted) setState(() => error = '$failure');
      } finally {
        if (context.mounted) setState(() => progress = null);
      }
    }

    await showSectionedDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => SectionedDialog(
          title: group == null ? 'Add connection' : 'Edit connection',
          canClose: progress == null,
          sections: [
            DialogSection('Connection', [
              MacosPopupButton<bool>(
                value: remote,
                items: const [
                  MacosPopupMenuItem(value: false, child: Text('Localhost')),
                  MacosPopupMenuItem(value: true, child: Text('SSH')),
                ],
                onChanged: progress == null
                    ? (value) => setState(() => remote = value ?? false)
                    : null,
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _ConnectionField(
                      label: 'Connection name',
                      controller: label,
                      enabled: progress == null,
                    ),
                  ),
                  if (remote) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ConnectionField(
                        label: 'Username',
                        controller: username,
                        enabled: progress == null,
                      ),
                    ),
                  ],
                ],
              ),
              if (remote) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _ConnectionField(
                        label: 'Host',
                        controller: host,
                        enabled: progress == null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 90,
                      child: _ConnectionField(
                        label: 'Port',
                        controller: port,
                        enabled: progress == null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    MacosCheckbox(
                      value: compressSsh,
                      onChanged: progress == null
                          ? (value) => setState(() => compressSsh = value)
                          : null,
                    ),
                    const SizedBox(width: 7),
                    const Text('SSH compression'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Windows remote hosts are experimental. Daemon startup and '
                  'connectivity may be unreliable.',
                  style: MacosTheme.of(context).typography.caption1,
                ),
              ],
            ]),
            if (remote)
              DialogSection('Authentication', [
                const Text('SSH public key'),
                const SizedBox(height: 6),
                Text(
                  'Set up SSH public-key authentication before connecting. '
                  'Password authentication is unsupported. If your key has '
                  'a passphrase, load it into ssh-agent first.',
                  style: MacosTheme.of(context).typography.caption1,
                ),
              ]),
            if (remote)
              DialogSection('Port forwarding', [
                Text(
                  'Local -L listens on this Mac and connects to the SSH host. Remote -R listens on the SSH host and connects back to this Mac. SOCKS5 -D listens on this Mac and proxies TCP connections through SSH.',
                  style: MacosTheme.of(context).typography.caption1,
                ),
                const SizedBox(height: 6),
                for (final (index, rule) in forwards.indexed)
                  Padding(
                    key: ObjectKey(rule),
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _ForwardEditor(
                      rule: rule,
                      enabled: progress == null,
                      onDirectionChanged: (value) => setState(() {
                        forwards[index].mode = value;
                      }),
                      onRemove: () => setState(
                        () => removedForwards.add(forwards.removeAt(index)),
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
              ]),
            DialogSection('Daemon', [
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
              FormTextField(
                controller: path,
                placeholder: 'Daemon executable path (optional)',
                enabled: progress == null,
              ),
              if (group != null && group.enabled)
                PushButton(
                  controlSize: ControlSize.regular,
                  onPressed: progress != null
                      ? null
                      : () async {
                          final starting = group.daemonStopped;
                          if ((!starting &&
                                  !await confirmDaemonRestart(
                                    context,
                                    group,
                                  )) ||
                              !context.mounted) {
                            return;
                          }
                          setState(() {
                            progress = starting
                                ? 'Starting daemon…'
                                : 'Restarting daemon…';
                            error = null;
                          });
                          try {
                            if (starting) {
                              await state.startDaemon(group);
                            } else {
                              await state.restartDaemon(group, (message) {
                                if (context.mounted) {
                                  setState(() => progress = message);
                                }
                              });
                            }
                            if (context.mounted) {
                              setState(() {
                                progress = null;
                                error = group.error;
                                daemonStatus = null;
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
                  child: Text(
                    group.daemonStopped ? 'Start daemon' : 'Restart daemon',
                  ),
                ),
              if (group != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: ListenableBuilder(
                    listenable: state,
                    builder: (_, _) {
                      final canManage = group.connected && progress == null;
                      if (canManage) daemonStatus ??= readStatus(group);
                      return FutureBuilder<rpc.DaemonLifecycleStatus>(
                        future: daemonStatus,
                        builder: (statusContext, snapshot) {
                          final status = snapshot.data;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Installation on ${group.profile.label}',
                                style: MacosTheme.of(statusContext)
                                    .typography
                                    .headline,
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  PushButton(
                                    controlSize: ControlSize.regular,
                                    onPressed: canManage
                                        ? () => changeInstallation(
                                            context,
                                            setState,
                                            group,
                                            uninstall: false,
                                          )
                                        : null,
                                    child: Text(
                                      status?.startupRegistered == true
                                          ? 'Reinstall daemon'
                                          : 'Install daemon',
                                    ),
                                  ),
                                  PushButton(
                                    controlSize: ControlSize.regular,
                                    secondary: true,
                                    onPressed: canManage
                                        ? () => changeInstallation(
                                            context,
                                            setState,
                                            group,
                                            uninstall: true,
                                          )
                                        : null,
                                    child: const Text('Uninstall daemon…'),
                                  ),
                                  PushButton(
                                    controlSize: ControlSize.regular,
                                    secondary: true,
                                    onPressed: canManage
                                        ? () {
                                            final pending = readStatus(group);
                                            setState(() {
                                              daemonStatus = pending;
                                            });
                                          }
                                        : null,
                                    child: const Text('Refresh status'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting)
                                const Text('Checking daemon status…')
                              else if (snapshot.hasError)
                                Text('Could not read status: ${snapshot.error}')
                              else if (status != null) ...[
                                if (!group.connected && !group.daemonStopped)
                                  const Text('Last reported status'),
                                _DaemonInstallationStatus(status: status),
                              ] else
                                const Text(
                                  'Connect to the daemon to manage its installation.',
                                ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
            ]),
          ],
          status: switch ((progress, error)) {
            (final message?, _) => Text(message),
            (_, final message?) => SelectableText(message),
            _ => null,
          },
          leadingAction: remote
              ? PushButton(
                  controlSize: ControlSize.regular,
                  secondary: true,
                  onPressed: progress != null
                      ? null
                      : () async {
                          final target = _sshTarget(host, username, port);
                          if (target == null) {
                            setState(() => error = 'Enter valid SSH settings.');
                            return;
                          }
                          setState(() {
                            progress = 'Testing SSH authentication…';
                            error = null;
                          });
                          try {
                            await SshSetup(
                              target.host,
                              target.port,
                              compress: compressSsh,
                            ).testAuthentication();
                            if (context.mounted) {
                              setState(
                                () => error = 'SSH authentication succeeded.',
                              );
                            }
                          } catch (failure) {
                            if (context.mounted)
                              setState(() => error = '$failure');
                          } finally {
                            if (context.mounted)
                              setState(() => progress = null);
                          }
                        },
                  child: const Text('Test connection'),
                )
              : null,
          actions: [
            PushButton(
              controlSize: ControlSize.regular,
              secondary: true,
              onPressed: progress != null ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            PushButton(
              controlSize: ControlSize.regular,
              onPressed: progress != null
                  ? null
                  : () async {
                      final target = _sshTarget(host, username, port);
                      if (label.text.trim().isEmpty ||
                          state.connections.any(
                            (item) =>
                                item != group &&
                                item.profile.label == label.text.trim(),
                          ) ||
                          (remote && target == null)) {
                        setState(
                          () => error =
                              'Enter a unique label and valid SSH settings.',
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
                        port: remote ? target?.port : null,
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
                                  builder: (dialogContext) => MacosAlertDialog(
                                    appIcon: const MacosIcon(
                                      CupertinoIcons.arrow_up_circle,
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
                                      controlSize: ControlSize.large,
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, false),
                                      child: const Text('Cancel'),
                                    ),
                                    primaryButton: PushButton(
                                      controlSize: ControlSize.large,
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, true),
                                      child: const Text('Upload and activate'),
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
                        onSaved(profile.label);
                        if (context.mounted) Navigator.pop(context);
                      } catch (failure) {
                        if (context.mounted)
                          setState(() {
                            progress = null;
                            error = '$failure';
                          });
                      }
                    },
              child: Text(group == null ? 'Connect' : 'Save changes'),
            ),
          ],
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

class _ConnectionField extends StatelessWidget {
  const _ConnectionField({
    required this.label,
    required this.controller,
    required this.enabled,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label),
      const SizedBox(height: 4),
      FormTextField(controller: controller, enabled: enabled),
    ],
  );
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
  final ValueChanged<String> onDirectionChanged;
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
          MacosPopupButton<String>(
            value: rule.mode,
            items: const [
              MacosPopupMenuItem(value: 'local', child: Text('Local -L →')),
              MacosPopupMenuItem(value: 'remote', child: Text('Remote -R ←')),
              MacosPopupMenuItem(value: 'dynamic', child: Text('SOCKS5 -D')),
            ],
            onChanged: enabled
                ? (value) => onDirectionChanged(value ?? rule.mode)
                : null,
          ),
          if (rule.mode != 'dynamic') ...[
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
          ],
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
    : mode = rule?.dynamicProxy == true
          ? 'dynamic'
          : rule?.remote == true
          ? 'remote'
          : 'local',
      leftHost = TextEditingController(text: '127.0.0.1'),
      leftPort = TextEditingController(text: rule?.listenPort.toString()),
      rightHost = TextEditingController(text: rule?.host ?? '127.0.0.1'),
      rightPort = TextEditingController(text: rule?.port.toString());

  String mode;
  bool get remote => mode == 'remote';
  final TextEditingController leftHost, leftPort, rightHost, rightPort;

  SshForward toRule() {
    final listenPort = int.tryParse(leftPort.text.trim());
    if (mode == 'dynamic') {
      if (listenPort == null || listenPort < 1 || listenPort > 65535) {
        throw const FormatException(
          'Enter a SOCKS5 listen port from 1 to 65535.',
        );
      }
      return SshForward.dynamic(listenPort);
    }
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

class _DaemonInstallationStatus extends StatelessWidget {
  const _DaemonInstallationStatus({required this.status});

  final rpc.DaemonLifecycleStatus status;

  @override
  Widget build(BuildContext context) {
    final fields = [
      (
        'Installed version',
        status.installed ? status.installedVersion : 'None',
      ),
      ('Running version', status.running ? status.runningVersion : 'Stopped'),
      ('Login startup', status.startupRegistered ? 'Enabled' : 'Disabled'),
      ('Startup mechanism', status.startupMechanism),
      if (status.installed)
        ('Installed executable', status.installedExecutable),
      if (status.running) ('Running executable', status.runningExecutable),
      ('Workspace config', status.workspaceConfig),
      ('Log file', status.logPath),
      ('Host OS', status.hostOperatingSystem),
      ('Architecture', status.hostArchitecture),
    ];
    return Column(
      children: [
        for (final (label, value) in fields)
          if (value.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 130, child: Text(label)),
                  Expanded(child: Text(value)),
                ],
              ),
            ),
      ],
    );
  }
}
