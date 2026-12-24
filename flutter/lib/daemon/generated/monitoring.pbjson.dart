// This is a generated file - do not edit.
//
// Generated from monitoring.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use monitorRequestDescriptor instead')
const MonitorRequest$json = {
  '1': 'MonitorRequest',
  '2': [
    {
      '1': 'include_processes',
      '3': 1,
      '4': 1,
      '5': 8,
      '10': 'includeProcesses'
    },
  ],
};

/// Descriptor for `MonitorRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List monitorRequestDescriptor = $convert.base64Decode(
    'Cg5Nb25pdG9yUmVxdWVzdBIrChFpbmNsdWRlX3Byb2Nlc3NlcxgBIAEoCFIQaW5jbHVkZVByb2'
    'Nlc3Nlcw==');

@$core.Deprecated('Use systemSnapshotDescriptor instead')
const SystemSnapshot$json = {
  '1': 'SystemSnapshot',
  '2': [
    {
      '1': 'sampled_at_unix_ms',
      '3': 1,
      '4': 1,
      '5': 4,
      '10': 'sampledAtUnixMs'
    },
    {
      '1': 'cpu',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.CpuMetrics',
      '10': 'cpu'
    },
    {
      '1': 'memory',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.MemoryMetrics',
      '10': 'memory'
    },
    {
      '1': 'processes',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.ProcessMetrics',
      '10': 'processes'
    },
    {'1': 'process_count', '3': 5, '4': 1, '5': 4, '10': 'processCount'},
    {
      '1': 'gpus',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.GpuMetrics',
      '10': 'gpus'
    },
    {
      '1': 'processes_truncated',
      '3': 7,
      '4': 1,
      '5': 8,
      '10': 'processesTruncated'
    },
    {
      '1': 'gpu_diagnostic',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.GpuDiagnostic',
      '10': 'gpuDiagnostic'
    },
  ],
};

/// Descriptor for `SystemSnapshot`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List systemSnapshotDescriptor = $convert.base64Decode(
    'Cg5TeXN0ZW1TbmFwc2hvdBIrChJzYW1wbGVkX2F0X3VuaXhfbXMYASABKARSD3NhbXBsZWRBdF'
    'VuaXhNcxI4CgNjcHUYAiABKAsyJi5zZXh5dGVybWluYWwubW9uaXRvcmluZy52MS5DcHVNZXRy'
    'aWNzUgNjcHUSQQoGbWVtb3J5GAMgASgLMikuc2V4eXRlcm1pbmFsLm1vbml0b3JpbmcudjEuTW'
    'Vtb3J5TWV0cmljc1IGbWVtb3J5EkgKCXByb2Nlc3NlcxgEIAMoCzIqLnNleHl0ZXJtaW5hbC5t'
    'b25pdG9yaW5nLnYxLlByb2Nlc3NNZXRyaWNzUglwcm9jZXNzZXMSIwoNcHJvY2Vzc19jb3VudB'
    'gFIAEoBFIMcHJvY2Vzc0NvdW50EjoKBGdwdXMYBiABKAsyJi5zZXh5dGVybWluYWwubW9uaXRv'
    'cmluZy52MS5HcHVNZXRyaWNzUgRncHVzEi8KE3Byb2Nlc3Nlc190cnVuY2F0ZWQYByABKAhSEn'
    'Byb2Nlc3Nlc1RydW5jYXRlZBJQCg5ncHVfZGlhZ25vc3RpYxgIIAEoCzIpLnNleHl0ZXJtaW5h'
    'bC5tb25pdG9yaW5nLnYxLkdwdURpYWdub3N0aWNSDWdwdURpYWdub3N0aWM=');

@$core.Deprecated('Use gpuDiagnosticDescriptor instead')
const GpuDiagnostic$json = {
  '1': 'GpuDiagnostic',
  '2': [
    {
      '1': 'reason',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.monitoring.v1.GpuDiagnostic.Reason',
      '10': 'reason'
    },
    {'1': 'detail', '3': 2, '4': 1, '5': 9, '10': 'detail'},
  ],
  '4': [GpuDiagnostic_Reason$json],
};

@$core.Deprecated('Use gpuDiagnosticDescriptor instead')
const GpuDiagnostic_Reason$json = {
  '1': 'Reason',
  '2': [
    {'1': 'UNKNOWN', '2': 0},
    {'1': 'UNSUPPORTED_PLATFORM', '2': 1},
    {'1': 'TOOL_NOT_FOUND', '2': 2},
    {'1': 'TOOL_FAILED', '2': 3},
    {'1': 'TOOL_TIMED_OUT', '2': 4},
    {'1': 'NO_DEVICES', '2': 5},
    {'1': 'INVALID_OUTPUT', '2': 6},
  ],
};

/// Descriptor for `GpuDiagnostic`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List gpuDiagnosticDescriptor = $convert.base64Decode(
    'Cg1HcHVEaWFnbm9zdGljEkgKBnJlYXNvbhgBIAEoDjIwLnNleHl0ZXJtaW5hbC5tb25pdG9yaW'
    '5nLnYxLkdwdURpYWdub3N0aWMuUmVhc29uUgZyZWFzb24SFgoGZGV0YWlsGAIgASgJUgZkZXRh'
    'aWwijAEKBlJlYXNvbhILCgdVTktOT1dOEAASGAoUVU5TVVBQT1JURURfUExBVEZPUk0QARISCg'
    '5UT09MX05PVF9GT1VORBACEg8KC1RPT0xfRkFJTEVEEAMSEgoOVE9PTF9USU1FRF9PVVQQBBIO'
    'CgpOT19ERVZJQ0VTEAUSEgoOSU5WQUxJRF9PVVRQVVQQBg==');

@$core.Deprecated('Use cpuMetricsDescriptor instead')
const CpuMetrics$json = {
  '1': 'CpuMetrics',
  '2': [
    {'1': 'usage_percent', '3': 1, '4': 1, '5': 2, '10': 'usagePercent'},
    {
      '1': 'logical_cpu_usage_percent',
      '3': 2,
      '4': 3,
      '5': 2,
      '10': 'logicalCpuUsagePercent'
    },
  ],
};

/// Descriptor for `CpuMetrics`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cpuMetricsDescriptor = $convert.base64Decode(
    'CgpDcHVNZXRyaWNzEiMKDXVzYWdlX3BlcmNlbnQYASABKAJSDHVzYWdlUGVyY2VudBI5Chlsb2'
    'dpY2FsX2NwdV91c2FnZV9wZXJjZW50GAIgAygCUhZsb2dpY2FsQ3B1VXNhZ2VQZXJjZW50');

@$core.Deprecated('Use memoryMetricsDescriptor instead')
const MemoryMetrics$json = {
  '1': 'MemoryMetrics',
  '2': [
    {'1': 'total_bytes', '3': 1, '4': 1, '5': 4, '10': 'totalBytes'},
    {'1': 'available_bytes', '3': 2, '4': 1, '5': 4, '10': 'availableBytes'},
    {'1': 'used_bytes', '3': 3, '4': 1, '5': 4, '10': 'usedBytes'},
    {'1': 'swap_total_bytes', '3': 4, '4': 1, '5': 4, '10': 'swapTotalBytes'},
    {'1': 'swap_used_bytes', '3': 5, '4': 1, '5': 4, '10': 'swapUsedBytes'},
  ],
};

/// Descriptor for `MemoryMetrics`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List memoryMetricsDescriptor = $convert.base64Decode(
    'Cg1NZW1vcnlNZXRyaWNzEh8KC3RvdGFsX2J5dGVzGAEgASgEUgp0b3RhbEJ5dGVzEicKD2F2YW'
    'lsYWJsZV9ieXRlcxgCIAEoBFIOYXZhaWxhYmxlQnl0ZXMSHQoKdXNlZF9ieXRlcxgDIAEoBFIJ'
    'dXNlZEJ5dGVzEigKEHN3YXBfdG90YWxfYnl0ZXMYBCABKARSDnN3YXBUb3RhbEJ5dGVzEiYKD3'
    'N3YXBfdXNlZF9ieXRlcxgFIAEoBFINc3dhcFVzZWRCeXRlcw==');

@$core.Deprecated('Use processMetricsDescriptor instead')
const ProcessMetrics$json = {
  '1': 'ProcessMetrics',
  '2': [
    {'1': 'pid', '3': 1, '4': 1, '5': 13, '10': 'pid'},
    {
      '1': 'parent_pid',
      '3': 2,
      '4': 1,
      '5': 13,
      '9': 0,
      '10': 'parentPid',
      '17': true
    },
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
    {'1': 'cpu_usage_percent', '3': 4, '4': 1, '5': 2, '10': 'cpuUsagePercent'},
    {
      '1': 'resident_memory_bytes',
      '3': 5,
      '4': 1,
      '5': 4,
      '10': 'residentMemoryBytes'
    },
    {
      '1': 'started_at_unix_seconds',
      '3': 6,
      '4': 1,
      '5': 4,
      '10': 'startedAtUnixSeconds'
    },
  ],
  '8': [
    {'1': '_parent_pid'},
  ],
};

/// Descriptor for `ProcessMetrics`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List processMetricsDescriptor = $convert.base64Decode(
    'Cg5Qcm9jZXNzTWV0cmljcxIQCgNwaWQYASABKA1SA3BpZBIiCgpwYXJlbnRfcGlkGAIgASgNSA'
    'BSCXBhcmVudFBpZIgBARISCgRuYW1lGAMgASgJUgRuYW1lEioKEWNwdV91c2FnZV9wZXJjZW50'
    'GAQgASgCUg9jcHVVc2FnZVBlcmNlbnQSMgoVcmVzaWRlbnRfbWVtb3J5X2J5dGVzGAUgASgEUh'
    'NyZXNpZGVudE1lbW9yeUJ5dGVzEjUKF3N0YXJ0ZWRfYXRfdW5peF9zZWNvbmRzGAYgASgEUhRz'
    'dGFydGVkQXRVbml4U2Vjb25kc0INCgtfcGFyZW50X3BpZA==');

@$core.Deprecated('Use gpuMetricsDescriptor instead')
const GpuMetrics$json = {
  '1': 'GpuMetrics',
  '2': [
    {
      '1': 'devices',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.GpuDevice',
      '10': 'devices'
    },
  ],
};

/// Descriptor for `GpuMetrics`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List gpuMetricsDescriptor = $convert.base64Decode(
    'CgpHcHVNZXRyaWNzEj8KB2RldmljZXMYASADKAsyJS5zZXh5dGVybWluYWwubW9uaXRvcmluZy'
    '52MS5HcHVEZXZpY2VSB2RldmljZXM=');

@$core.Deprecated('Use gpuDeviceDescriptor instead')
const GpuDevice$json = {
  '1': 'GpuDevice',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'utilization_percent',
      '3': 3,
      '4': 1,
      '5': 2,
      '9': 0,
      '10': 'utilizationPercent',
      '17': true
    },
    {
      '1': 'memory_total_bytes',
      '3': 4,
      '4': 1,
      '5': 4,
      '9': 1,
      '10': 'memoryTotalBytes',
      '17': true
    },
    {
      '1': 'memory_used_bytes',
      '3': 5,
      '4': 1,
      '5': 4,
      '9': 2,
      '10': 'memoryUsedBytes',
      '17': true
    },
    {
      '1': 'temperature_celsius',
      '3': 6,
      '4': 1,
      '5': 2,
      '9': 3,
      '10': 'temperatureCelsius',
      '17': true
    },
    {
      '1': 'power_watts',
      '3': 7,
      '4': 1,
      '5': 2,
      '9': 4,
      '10': 'powerWatts',
      '17': true
    },
    {
      '1': 'fan_speed_percent',
      '3': 8,
      '4': 1,
      '5': 2,
      '9': 5,
      '10': 'fanSpeedPercent',
      '17': true
    },
  ],
  '8': [
    {'1': '_utilization_percent'},
    {'1': '_memory_total_bytes'},
    {'1': '_memory_used_bytes'},
    {'1': '_temperature_celsius'},
    {'1': '_power_watts'},
    {'1': '_fan_speed_percent'},
  ],
};

/// Descriptor for `GpuDevice`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List gpuDeviceDescriptor = $convert.base64Decode(
    'CglHcHVEZXZpY2USDgoCaWQYASABKAlSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSNAoTdXRpbG'
    'l6YXRpb25fcGVyY2VudBgDIAEoAkgAUhJ1dGlsaXphdGlvblBlcmNlbnSIAQESMQoSbWVtb3J5'
    'X3RvdGFsX2J5dGVzGAQgASgESAFSEG1lbW9yeVRvdGFsQnl0ZXOIAQESLwoRbWVtb3J5X3VzZW'
    'RfYnl0ZXMYBSABKARIAlIPbWVtb3J5VXNlZEJ5dGVziAEBEjQKE3RlbXBlcmF0dXJlX2NlbHNp'
    'dXMYBiABKAJIA1ISdGVtcGVyYXR1cmVDZWxzaXVziAEBEiQKC3Bvd2VyX3dhdHRzGAcgASgCSA'
    'RSCnBvd2VyV2F0dHOIAQESLwoRZmFuX3NwZWVkX3BlcmNlbnQYCCABKAJIBVIPZmFuU3BlZWRQ'
    'ZXJjZW50iAEBQhYKFF91dGlsaXphdGlvbl9wZXJjZW50QhUKE19tZW1vcnlfdG90YWxfYnl0ZX'
    'NCFAoSX21lbW9yeV91c2VkX2J5dGVzQhYKFF90ZW1wZXJhdHVyZV9jZWxzaXVzQg4KDF9wb3dl'
    'cl93YXR0c0IUChJfZmFuX3NwZWVkX3BlcmNlbnQ=');

@$core.Deprecated('Use hardwareInfoRequestDescriptor instead')
const HardwareInfoRequest$json = {
  '1': 'HardwareInfoRequest',
};

/// Descriptor for `HardwareInfoRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List hardwareInfoRequestDescriptor =
    $convert.base64Decode('ChNIYXJkd2FyZUluZm9SZXF1ZXN0');

@$core.Deprecated('Use hardwareInfoDescriptor instead')
const HardwareInfo$json = {
  '1': 'HardwareInfo',
  '2': [
    {
      '1': 'logical_cpus',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.LogicalCpuInfo',
      '10': 'logicalCpus'
    },
    {
      '1': 'physical_core_count',
      '3': 2,
      '4': 1,
      '5': 13,
      '9': 0,
      '10': 'physicalCoreCount',
      '17': true
    },
    {
      '1': 'total_memory_bytes',
      '3': 3,
      '4': 1,
      '5': 4,
      '9': 1,
      '10': 'totalMemoryBytes',
      '17': true
    },
    {
      '1': 'gpus',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.GpuInventory',
      '10': 'gpus'
    },
    {
      '1': 'memory_modules',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.MemoryInventory',
      '10': 'memoryModules'
    },
  ],
  '8': [
    {'1': '_physical_core_count'},
    {'1': '_total_memory_bytes'},
  ],
};

/// Descriptor for `HardwareInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List hardwareInfoDescriptor = $convert.base64Decode(
    'CgxIYXJkd2FyZUluZm8STQoMbG9naWNhbF9jcHVzGAEgAygLMiouc2V4eXRlcm1pbmFsLm1vbm'
    'l0b3JpbmcudjEuTG9naWNhbENwdUluZm9SC2xvZ2ljYWxDcHVzEjMKE3BoeXNpY2FsX2NvcmVf'
    'Y291bnQYAiABKA1IAFIRcGh5c2ljYWxDb3JlQ291bnSIAQESMQoSdG90YWxfbWVtb3J5X2J5dG'
    'VzGAMgASgESAFSEHRvdGFsTWVtb3J5Qnl0ZXOIAQESPAoEZ3B1cxgEIAEoCzIoLnNleHl0ZXJt'
    'aW5hbC5tb25pdG9yaW5nLnYxLkdwdUludmVudG9yeVIEZ3B1cxJSCg5tZW1vcnlfbW9kdWxlcx'
    'gFIAEoCzIrLnNleHl0ZXJtaW5hbC5tb25pdG9yaW5nLnYxLk1lbW9yeUludmVudG9yeVINbWVt'
    'b3J5TW9kdWxlc0IWChRfcGh5c2ljYWxfY29yZV9jb3VudEIVChNfdG90YWxfbWVtb3J5X2J5dG'
    'Vz');

@$core.Deprecated('Use logicalCpuInfoDescriptor instead')
const LogicalCpuInfo$json = {
  '1': 'LogicalCpuInfo',
  '2': [
    {'1': 'index', '3': 1, '4': 1, '5': 13, '10': 'index'},
    {'1': 'label', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'label', '17': true},
    {'1': 'vendor', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'vendor', '17': true},
    {'1': 'model', '3': 4, '4': 1, '5': 9, '9': 2, '10': 'model', '17': true},
  ],
  '8': [
    {'1': '_label'},
    {'1': '_vendor'},
    {'1': '_model'},
  ],
};

/// Descriptor for `LogicalCpuInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List logicalCpuInfoDescriptor = $convert.base64Decode(
    'Cg5Mb2dpY2FsQ3B1SW5mbxIUCgVpbmRleBgBIAEoDVIFaW5kZXgSGQoFbGFiZWwYAiABKAlIAF'
    'IFbGFiZWyIAQESGwoGdmVuZG9yGAMgASgJSAFSBnZlbmRvcogBARIZCgVtb2RlbBgEIAEoCUgC'
    'UgVtb2RlbIgBAUIICgZfbGFiZWxCCQoHX3ZlbmRvckIICgZfbW9kZWw=');

@$core.Deprecated('Use gpuInventoryDescriptor instead')
const GpuInventory$json = {
  '1': 'GpuInventory',
  '2': [
    {
      '1': 'devices',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.GpuInfo',
      '10': 'devices'
    },
  ],
};

/// Descriptor for `GpuInventory`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List gpuInventoryDescriptor = $convert.base64Decode(
    'CgxHcHVJbnZlbnRvcnkSPQoHZGV2aWNlcxgBIAMoCzIjLnNleHl0ZXJtaW5hbC5tb25pdG9yaW'
    '5nLnYxLkdwdUluZm9SB2RldmljZXM=');

@$core.Deprecated('Use gpuInfoDescriptor instead')
const GpuInfo$json = {
  '1': 'GpuInfo',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'model', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'model', '17': true},
    {'1': 'vendor', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'vendor', '17': true},
    {
      '1': 'memory_bytes',
      '3': 4,
      '4': 1,
      '5': 4,
      '9': 2,
      '10': 'memoryBytes',
      '17': true
    },
    {
      '1': 'unified_memory',
      '3': 5,
      '4': 1,
      '5': 8,
      '9': 3,
      '10': 'unifiedMemory',
      '17': true
    },
  ],
  '8': [
    {'1': '_model'},
    {'1': '_vendor'},
    {'1': '_memory_bytes'},
    {'1': '_unified_memory'},
  ],
};

/// Descriptor for `GpuInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List gpuInfoDescriptor = $convert.base64Decode(
    'CgdHcHVJbmZvEg4KAmlkGAEgASgJUgJpZBIZCgVtb2RlbBgCIAEoCUgAUgVtb2RlbIgBARIbCg'
    'Z2ZW5kb3IYAyABKAlIAVIGdmVuZG9yiAEBEiYKDG1lbW9yeV9ieXRlcxgEIAEoBEgCUgttZW1v'
    'cnlCeXRlc4gBARIqCg51bmlmaWVkX21lbW9yeRgFIAEoCEgDUg11bmlmaWVkTWVtb3J5iAEBQg'
    'gKBl9tb2RlbEIJCgdfdmVuZG9yQg8KDV9tZW1vcnlfYnl0ZXNCEQoPX3VuaWZpZWRfbWVtb3J5');

@$core.Deprecated('Use memoryInventoryDescriptor instead')
const MemoryInventory$json = {
  '1': 'MemoryInventory',
  '2': [
    {
      '1': 'modules',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.monitoring.v1.MemoryModule',
      '10': 'modules'
    },
  ],
};

/// Descriptor for `MemoryInventory`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List memoryInventoryDescriptor = $convert.base64Decode(
    'Cg9NZW1vcnlJbnZlbnRvcnkSQgoHbW9kdWxlcxgBIAMoCzIoLnNleHl0ZXJtaW5hbC5tb25pdG'
    '9yaW5nLnYxLk1lbW9yeU1vZHVsZVIHbW9kdWxlcw==');

@$core.Deprecated('Use memoryModuleDescriptor instead')
const MemoryModule$json = {
  '1': 'MemoryModule',
  '2': [
    {'1': 'slot', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'slot', '17': true},
    {'1': 'model', '3': 2, '4': 1, '5': 9, '9': 1, '10': 'model', '17': true},
    {
      '1': 'capacity_bytes',
      '3': 3,
      '4': 1,
      '5': 4,
      '9': 2,
      '10': 'capacityBytes',
      '17': true
    },
  ],
  '8': [
    {'1': '_slot'},
    {'1': '_model'},
    {'1': '_capacity_bytes'},
  ],
};

/// Descriptor for `MemoryModule`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List memoryModuleDescriptor = $convert.base64Decode(
    'CgxNZW1vcnlNb2R1bGUSFwoEc2xvdBgBIAEoCUgAUgRzbG90iAEBEhkKBW1vZGVsGAIgASgJSA'
    'FSBW1vZGVsiAEBEioKDmNhcGFjaXR5X2J5dGVzGAMgASgESAJSDWNhcGFjaXR5Qnl0ZXOIAQFC'
    'BwoFX3Nsb3RCCAoGX21vZGVsQhEKD19jYXBhY2l0eV9ieXRlcw==');
