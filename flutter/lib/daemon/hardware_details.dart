import 'generated/monitoring.pbgrpc.dart';

List<(String, String?)> hardwareFields(HardwareInfo info) {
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
