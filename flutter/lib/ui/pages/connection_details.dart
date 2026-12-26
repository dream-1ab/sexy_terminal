import 'package:flutter/material.dart' show SelectionArea;
import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart' show CallOptions;
import 'package:macos_ui/macos_ui.dart';

import '../../app_state.dart';
import '../../daemon/daemon_binaries.dart';
import '../../daemon/generated/monitoring.pbgrpc.dart';

Future<void> showConnectionDetails(
  BuildContext context,
  ConnectionGroup group,
) async {
  final connection = group.error == null ? group.connection : null;
  final hardware = connection?.monitor.getHardwareInfo(
    HardwareInfoRequest(),
    options: CallOptions(timeout: const Duration(seconds: 8)),
  );
  final status = group.lastDaemonStatus;
  final profile = group.profile;
  await showMacosSheet<void>(
    context: context,
    builder: (context) {
      final typography = MacosTheme.of(context).typography;
      return MacosSheet(
        insetPadding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 560,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${profile.label} connection details',
                  style: typography.title3,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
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
                                    : 'Localhost',
                              ),
                              ('Client expects daemon', daemonVersion),
                              if (group.error case final error?)
                                ('Error', error),
                            ],
                          ),
                          _DetailsSection(
                            title: group.connected
                                ? 'Daemon'
                                : 'Last reported daemon',
                            fields: [
                              ('Version', status?.version),
                              ('Running executable', status?.executable),
                              ('Workspace config', status?.profiles),
                              ('Working directory', status?.workingDirectory),
                              ('Executable setting', profile.executable),
                            ],
                          ),
                          _DetailsSection(
                            title: 'Target system',
                            fields: [
                              ('Host name', status?.hostname),
                              ('Operating system', status?.operatingSystem),
                              ('Architecture', status?.architecture),
                              ('Kernel', status?.kernelVersion),
                            ],
                          ),
                          FutureBuilder<HardwareInfo>(
                            future: hardware,
                            builder: (context, snapshot) {
                              if (snapshot.data case final info?) {
                                return _DetailsSection(
                                  title: 'Hardware',
                                  fields: _hardwareFields(info),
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
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: PushButton(
                    controlSize: ControlSize.regular,
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

List<(String, String?)> _hardwareFields(HardwareInfo info) {
  final cpuModels = {
    for (final cpu in info.logicalCpus)
      if (cpu.model.isNotEmpty) cpu.model,
  };
  return [
    ('CPU', cpuModels.isEmpty ? null : cpuModels.join(', ')),
    if (info.hasPhysicalCoreCount())
      ('Physical cores', info.physicalCoreCount.toString()),
    if (info.logicalCpus.isNotEmpty)
      ('Logical CPUs', info.logicalCpus.length.toString()),
    (
      'System RAM',
      info.hasTotalMemoryBytes()
          ? _gib(info.totalMemoryBytes.toDouble())
          : null,
    ),
    if (info.gpus.devices.isEmpty) ('GPUs', null),
    for (final (index, gpu) in info.gpus.devices.indexed)
      (
        'GPU ${index + 1}',
        [
          gpu.model.isEmpty ? gpu.id : gpu.model,
          if (gpu.hasMemoryBytes()) _gib(gpu.memoryBytes.toDouble()),
          if (gpu.unifiedMemory) 'Unified memory',
        ].join(' · '),
      ),
    for (final (index, module) in info.memoryModules.modules.indexed)
      (
        module.slot.isEmpty ? 'Memory module ${index + 1}' : module.slot,
        [
          if (module.model.isNotEmpty) module.model,
          if (module.hasCapacityBytes()) _gib(module.capacityBytes.toDouble()),
        ].join(' · '),
      ),
  ];
}

String _gib(double bytes) =>
    '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GiB';

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({required this.title, required this.fields});

  final String title;
  final List<(String, String?)> fields;

  @override
  Widget build(BuildContext context) {
    final theme = MacosTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.typography.headline),
          const SizedBox(height: 6),
          for (final (label, value) in fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text.rich(
                TextSpan(
                  text: '$label  ',
                  style: theme.typography.caption1,
                  children: [
                    TextSpan(
                      text: value == null || value.isEmpty
                          ? 'Unavailable'
                          : value,
                      style: theme.typography.body,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
