import 'package:flutter/material.dart';
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:sexy_terminal/daemon/daemon_binaries.dart';
import 'package:sexy_terminal/daemon/generated/monitoring.pbgrpc.dart';
import 'package:sexy_terminal/daemon/generated/terminal.pbgrpc.dart' as rpc;
import 'package:sexy_terminal/daemon/hardware_details.dart';
import 'package:sexy_terminal/state/app_state.dart';

import 'daemon_manager.dart';

const _detailsDividerColor = Color(0x14ffffff);

Future<void> showConnectionDetails(
  BuildContext context,
  ConnectionGroup group, {
  required DateTime? checked,
}) async {
  final daemonVersion = await loadDaemonVersion();
  if (!context.mounted) return;
  final profile = group.profile;
  final daemon = group.lastDaemonStatus;
  final lifecycle = group.connected ? readDaemonLifecycle(group) : null;
  final hardware = group.connected
      ? group.connection?.monitor.getHardwareInfo(
          HardwareInfoRequest(),
          options: CallOptions(timeout: const Duration(seconds: 8)),
        )
      : null;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.96,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(
                'Connection details',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              trailing: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ),
            const Divider(height: 1, color: _detailsDividerColor),
            Expanded(
              child: FutureBuilder<HardwareInfo>(
                future: hardware,
                builder: (context, snapshot) => SelectionArea(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _detailsSection(context, 'Connection', [
                        ('Name', profile.label),
                        ('Status', group.statusLabel),
                        (
                          'Endpoint',
                          profile.remote
                              ? '${profile.sshTarget}:${profile.port ?? 22}'
                              : 'Localhost',
                        ),
                        (
                          'Last manual check',
                          checked == null
                              ? 'Not checked'
                              : MaterialLocalizations.of(
                                      context,
                                    ).formatShortDate(checked) +
                                    ' · ' +
                                    MaterialLocalizations.of(
                                      context,
                                    ).formatTimeOfDay(
                                      TimeOfDay.fromDateTime(checked),
                                    ),
                        ),
                        ('Last error', group.error),
                        (
                          'Port forwarding',
                          group.profile.forwards.isEmpty
                              ? null
                              : group.connection?.forwardingStatus.value.name,
                        ),
                        ('Forwarding error', group.connection?.forwardingError),
                      ]),
                      _detailsSection(context, 'Daemon', [
                        (
                          group.connected
                              ? 'Running version'
                              : 'Last reported version',
                          daemon?.version,
                        ),
                        ('Expected version', daemonVersion),
                        ('Configured command', profile.executable),
                        ('Running executable', daemon?.executable),
                        ('Configuration file', daemon?.profiles),
                        ('Working directory', daemon?.workingDirectory),
                      ]),
                      if (lifecycle != null)
                        FutureBuilder<rpc.DaemonLifecycleStatus>(
                          future: lifecycle,
                          builder: (context, snapshot) =>
                              _detailsSection(context, 'Daemon installation', [
                                if (snapshot.data case final status?)
                                  ...daemonLifecycleFields(status)
                                else
                                  (
                                    'Status',
                                    snapshot.hasError
                                        ? 'Unavailable'
                                        : 'Loading…',
                                  ),
                              ]),
                        ),
                      _detailsSection(context, 'Target system', [
                        ('Operating system', daemon?.operatingSystem),
                        ('Architecture', daemon?.architecture),
                        ('Hostname', daemon?.hostname),
                        ('Kernel', daemon?.kernelVersion),
                        if (snapshot.data case final info?)
                          ...hardwareFields(info)
                        else
                          (
                            'Hardware inventory',
                            hardware == null
                                ? 'Available when connected'
                                : snapshot.hasError
                                ? '${snapshot.error}'
                                : 'Loading…',
                          ),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _detailsSection(
  BuildContext context,
  String title,
  List<(String, String?)> fields,
) {
  final theme = Theme.of(context);
  final rows = fields.where((field) => field.$2?.isNotEmpty == true);
  return Card(
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: _detailsDividerColor),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          for (final (index, (label, value)) in rows.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: _detailsDividerColor),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 9,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(flex: 11, child: Text(value!)),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
