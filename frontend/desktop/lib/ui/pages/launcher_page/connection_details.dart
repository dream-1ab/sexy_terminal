import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:macos_ui/macos_ui.dart';
import 'package:material_ui/material_ui.dart'
    show DefaultMaterialLocalizations, Divider, Icons, SelectionArea;

import '../../../state/app_state.dart';
import '../../../daemon/daemon_binaries.dart';
import '../../../daemon/hardware_details.dart';
import '../../../daemon/generated/monitoring.pbgrpc.dart';
import '../../../daemon/generated/terminal.pbgrpc.dart' as rpc;

Future<void> showConnectionDetails(
  BuildContext context,
  ConnectionGroup group,
) async {
  final daemonVersion = await loadDaemonVersion();
  if (!context.mounted) return;
  final connection = group.error == null ? group.connection : null;
  final hardware = connection?.monitor.getHardwareInfo(
    HardwareInfoRequest(),
    options: CallOptions(timeout: const Duration(seconds: 8)),
  );
  final lifecycle = group.connected
      ? connection?.client.getDaemonLifecycleStatus(
          rpc.Empty(),
          options: CallOptions(timeout: const Duration(seconds: 20)),
        )
      : null;
  final status = group.lastDaemonStatus;
  final profile = group.profile;
  await showMacosSheet<void>(
    context: context,
    builder: (context) {
      final theme = MacosTheme.of(context);
      return MacosSheet(
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 760,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${profile.remote ? profile.label : 'Local'} connection details',
                        style: theme.typography.title3,
                      ),
                    ),
                    MacosIconButton(
                      icon: const MacosIcon(Icons.close, size: 16),
                      semanticLabel: 'Close',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ColoredBox(
                  color: theme.brightness == Brightness.dark
                      ? const Color(0xFF141414)
                      : theme.canvasColor,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Localizations.override(
                      context: context,
                      delegates: const [DefaultMaterialLocalizations.delegate],
                      child: SelectionArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _DetailsSection(
                              title: 'Connection',
                              fields: [
                                ('Status', group.statusLabel),
                                (
                                  'Endpoint',
                                  profile.remote
                                      ? 'SSH · ${profile.sshTarget} · port ${profile.port ?? 'from SSH config'}'
                                      : 'Local',
                                ),
                                ('Client expects daemon', daemonVersion),
                                if (group.error case final error?)
                                  ('Error', error),
                              ],
                            ),
                            Divider(color: theme.dividerColor, height: 24),
                            FutureBuilder<rpc.DaemonLifecycleStatus>(
                              future: lifecycle,
                              builder: (context, snapshot) {
                                final info = snapshot.data;
                                return _DetailsSection(
                                  title: group.connected
                                      ? 'Daemon'
                                      : 'Last reported daemon',
                                  fields: [
                                    (
                                      'Running version',
                                      info == null
                                          ? status?.version
                                          : info.running
                                          ? info.runningVersion
                                          : 'Stopped',
                                    ),
                                    (
                                      'Running executable',
                                      info?.runningExecutable ??
                                          status?.executable,
                                    ),
                                    if (info != null) ...[
                                      (
                                        'Installed version',
                                        info.installed
                                            ? info.installedVersion
                                            : 'None',
                                      ),
                                      if (info.installed)
                                        (
                                          'Installed executable',
                                          info.installedExecutable,
                                        ),
                                      (
                                        'Login startup',
                                        info.startupRegistered
                                            ? 'Enabled'
                                            : 'Disabled',
                                      ),
                                      (
                                        'Startup mechanism',
                                        info.startupMechanism,
                                      ),
                                      ('Log file', info.logPath),
                                    ] else if (lifecycle != null)
                                      (
                                        'Installation status',
                                        snapshot.hasError
                                            ? 'Unavailable'
                                            : 'Loading…',
                                      ),
                                    (
                                      'Workspace config',
                                      info?.workspaceConfig ?? status?.profiles,
                                    ),
                                    (
                                      'Working directory',
                                      status?.workingDirectory,
                                    ),
                                    ('Executable setting', profile.executable),
                                  ],
                                );
                              },
                            ),
                            Divider(color: theme.dividerColor, height: 24),
                            _DetailsSection(
                              title: 'Target system',
                              fields: [
                                ('Host name', status?.hostname),
                                ('Operating system', status?.operatingSystem),
                                ('Architecture', status?.architecture),
                                ('Kernel', status?.kernelVersion),
                              ],
                            ),
                            Divider(color: theme.dividerColor, height: 24),
                            FutureBuilder<HardwareInfo>(
                              future: hardware,
                              builder: (context, snapshot) {
                                if (snapshot.data case final info?) {
                                  return _DetailsSection(
                                    title: 'Hardware',
                                    fields: hardwareFields(info),
                                  );
                                }
                                return _DetailsSection(
                                  title: 'Hardware',
                                  fields: [
                                    (
                                      'Inventory',
                                      hardware == null
                                          ? 'Available when connected'
                                          : snapshot.hasError
                                          ? 'Unavailable'
                                          : 'Loading…',
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PushButton(
                    controlSize: ControlSize.regular,
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({required this.title, required this.fields});

  final String title;
  final List<(String, String?)> fields;

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.typography.headline.copyWith(
              color: theme.primaryColor,
            ),
          ),
          const SizedBox(height: 10),
          for (final (label, value) in fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: SizedBox(
                      width: 168,
                      child: Text(
                        label,
                        style: theme.typography.body.copyWith(
                          color: theme.typography.caption1.color?.withValues(
                            alpha: 0.75,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Text(
                      value == null || value.isEmpty ? 'Unavailable' : value,
                      style: theme.typography.body,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
