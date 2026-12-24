// This is a generated file - do not edit.
//
// Generated from monitoring.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'monitoring.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'monitoring.pbenum.dart';

class MonitorRequest extends $pb.GeneratedMessage {
  factory MonitorRequest({
    $core.bool? includeProcesses,
  }) {
    final result = MonitorRequest._();
    if (includeProcesses != null) result.includeProcesses = includeProcesses;
    return result;
  }

  MonitorRequest._();

  factory MonitorRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MonitorRequest()..mergeFromBuffer(data, registry);
  factory MonitorRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MonitorRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MonitorRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: MonitorRequest.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'includeProcesses')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MonitorRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MonitorRequest copyWith(void Function(MonitorRequest) updates) =>
      super.copyWith((message) => updates(message as MonitorRequest))
          as MonitorRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MonitorRequest() / MonitorRequest.new instead')
  static MonitorRequest create() => MonitorRequest._();
  static $pb.GeneratedMessage $_createMessage() => MonitorRequest._();
  @$core.override
  MonitorRequest createEmptyInstance() => MonitorRequest._();
  @$core.pragma('dart2js:noInline')
  static MonitorRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MonitorRequest>(
          MonitorRequest.$_createMessage);
  static MonitorRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get includeProcesses => $_getBF(0);
  @$pb.TagNumber(1)
  set includeProcesses($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIncludeProcesses() => $_has(0);
  @$pb.TagNumber(1)
  void clearIncludeProcesses() => $_clearField(1);
}

class SystemSnapshot extends $pb.GeneratedMessage {
  factory SystemSnapshot({
    $fixnum.Int64? sampledAtUnixMs,
    CpuMetrics? cpu,
    MemoryMetrics? memory,
    $core.Iterable<ProcessMetrics>? processes,
    $fixnum.Int64? processCount,
    GpuMetrics? gpus,
    $core.bool? processesTruncated,
    GpuDiagnostic? gpuDiagnostic,
  }) {
    final result = SystemSnapshot._();
    if (sampledAtUnixMs != null) result.sampledAtUnixMs = sampledAtUnixMs;
    if (cpu != null) result.cpu = cpu;
    if (memory != null) result.memory = memory;
    if (processes != null) result.processes.addAll(processes);
    if (processCount != null) result.processCount = processCount;
    if (gpus != null) result.gpus = gpus;
    if (processesTruncated != null)
      result.processesTruncated = processesTruncated;
    if (gpuDiagnostic != null) result.gpuDiagnostic = gpuDiagnostic;
    return result;
  }

  SystemSnapshot._();

  factory SystemSnapshot.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SystemSnapshot()..mergeFromBuffer(data, registry);
  factory SystemSnapshot.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SystemSnapshot()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SystemSnapshot',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: SystemSnapshot.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'sampledAtUnixMs', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOM<CpuMetrics>(2, _omitFieldNames ? '' : 'cpu',
        subBuilder: CpuMetrics.$_createMessage)
    ..aOM<MemoryMetrics>(3, _omitFieldNames ? '' : 'memory',
        subBuilder: MemoryMetrics.$_createMessage)
    ..pPM<ProcessMetrics>(4, _omitFieldNames ? '' : 'processes',
        subBuilder: ProcessMetrics.$_createMessage)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'processCount', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOM<GpuMetrics>(6, _omitFieldNames ? '' : 'gpus',
        subBuilder: GpuMetrics.$_createMessage)
    ..aOB(7, _omitFieldNames ? '' : 'processesTruncated')
    ..aOM<GpuDiagnostic>(8, _omitFieldNames ? '' : 'gpuDiagnostic',
        subBuilder: GpuDiagnostic.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SystemSnapshot clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SystemSnapshot copyWith(void Function(SystemSnapshot) updates) =>
      super.copyWith((message) => updates(message as SystemSnapshot))
          as SystemSnapshot;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SystemSnapshot() / SystemSnapshot.new instead')
  static SystemSnapshot create() => SystemSnapshot._();
  static $pb.GeneratedMessage $_createMessage() => SystemSnapshot._();
  @$core.override
  SystemSnapshot createEmptyInstance() => SystemSnapshot._();
  @$core.pragma('dart2js:noInline')
  static SystemSnapshot getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SystemSnapshot>(
          SystemSnapshot.$_createMessage);
  static SystemSnapshot? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get sampledAtUnixMs => $_getI64(0);
  @$pb.TagNumber(1)
  set sampledAtUnixMs($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSampledAtUnixMs() => $_has(0);
  @$pb.TagNumber(1)
  void clearSampledAtUnixMs() => $_clearField(1);

  @$pb.TagNumber(2)
  CpuMetrics get cpu => $_getN(1);
  @$pb.TagNumber(2)
  set cpu(CpuMetrics value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasCpu() => $_has(1);
  @$pb.TagNumber(2)
  void clearCpu() => $_clearField(2);
  @$pb.TagNumber(2)
  CpuMetrics ensureCpu() => $_ensure(1);

  @$pb.TagNumber(3)
  MemoryMetrics get memory => $_getN(2);
  @$pb.TagNumber(3)
  set memory(MemoryMetrics value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasMemory() => $_has(2);
  @$pb.TagNumber(3)
  void clearMemory() => $_clearField(3);
  @$pb.TagNumber(3)
  MemoryMetrics ensureMemory() => $_ensure(2);

  @$pb.TagNumber(4)
  $pb.PbList<ProcessMetrics> get processes => $_getList(3);

  @$pb.TagNumber(5)
  $fixnum.Int64 get processCount => $_getI64(4);
  @$pb.TagNumber(5)
  set processCount($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasProcessCount() => $_has(4);
  @$pb.TagNumber(5)
  void clearProcessCount() => $_clearField(5);

  /// Absent when GPU telemetry is unavailable.
  @$pb.TagNumber(6)
  GpuMetrics get gpus => $_getN(5);
  @$pb.TagNumber(6)
  set gpus(GpuMetrics value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasGpus() => $_has(5);
  @$pb.TagNumber(6)
  void clearGpus() => $_clearField(6);
  @$pb.TagNumber(6)
  GpuMetrics ensureGpus() => $_ensure(5);

  @$pb.TagNumber(7)
  $core.bool get processesTruncated => $_getBF(6);
  @$pb.TagNumber(7)
  set processesTruncated($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasProcessesTruncated() => $_has(6);
  @$pb.TagNumber(7)
  void clearProcessesTruncated() => $_clearField(7);

  @$pb.TagNumber(8)
  GpuDiagnostic get gpuDiagnostic => $_getN(7);
  @$pb.TagNumber(8)
  set gpuDiagnostic(GpuDiagnostic value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasGpuDiagnostic() => $_has(7);
  @$pb.TagNumber(8)
  void clearGpuDiagnostic() => $_clearField(8);
  @$pb.TagNumber(8)
  GpuDiagnostic ensureGpuDiagnostic() => $_ensure(7);
}

class GpuDiagnostic extends $pb.GeneratedMessage {
  factory GpuDiagnostic({
    GpuDiagnostic_Reason? reason,
    $core.String? detail,
  }) {
    final result = GpuDiagnostic._();
    if (reason != null) result.reason = reason;
    if (detail != null) result.detail = detail;
    return result;
  }

  GpuDiagnostic._();

  factory GpuDiagnostic.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuDiagnostic()..mergeFromBuffer(data, registry);
  factory GpuDiagnostic.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuDiagnostic()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GpuDiagnostic',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: GpuDiagnostic.$_createMessage)
    ..aE<GpuDiagnostic_Reason>(1, _omitFieldNames ? '' : 'reason',
        enumValues: GpuDiagnostic_Reason.values)
    ..aOS(2, _omitFieldNames ? '' : 'detail')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuDiagnostic clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuDiagnostic copyWith(void Function(GpuDiagnostic) updates) =>
      super.copyWith((message) => updates(message as GpuDiagnostic))
          as GpuDiagnostic;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GpuDiagnostic() / GpuDiagnostic.new instead')
  static GpuDiagnostic create() => GpuDiagnostic._();
  static $pb.GeneratedMessage $_createMessage() => GpuDiagnostic._();
  @$core.override
  GpuDiagnostic createEmptyInstance() => GpuDiagnostic._();
  @$core.pragma('dart2js:noInline')
  static GpuDiagnostic getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GpuDiagnostic>(
          GpuDiagnostic.$_createMessage);
  static GpuDiagnostic? _defaultInstance;

  @$pb.TagNumber(1)
  GpuDiagnostic_Reason get reason => $_getN(0);
  @$pb.TagNumber(1)
  set reason(GpuDiagnostic_Reason value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasReason() => $_has(0);
  @$pb.TagNumber(1)
  void clearReason() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get detail => $_getSZ(1);
  @$pb.TagNumber(2)
  set detail($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDetail() => $_has(1);
  @$pb.TagNumber(2)
  void clearDetail() => $_clearField(2);
}

class CpuMetrics extends $pb.GeneratedMessage {
  factory CpuMetrics({
    $core.double? usagePercent,
    $core.Iterable<$core.double>? logicalCpuUsagePercent,
  }) {
    final result = CpuMetrics._();
    if (usagePercent != null) result.usagePercent = usagePercent;
    if (logicalCpuUsagePercent != null)
      result.logicalCpuUsagePercent.addAll(logicalCpuUsagePercent);
    return result;
  }

  CpuMetrics._();

  factory CpuMetrics.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CpuMetrics()..mergeFromBuffer(data, registry);
  factory CpuMetrics.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CpuMetrics()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CpuMetrics',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: CpuMetrics.$_createMessage)
    ..aD(1, _omitFieldNames ? '' : 'usagePercent',
        fieldType: $pb.PbFieldType.OF)
    ..p<$core.double>(
        2, _omitFieldNames ? '' : 'logicalCpuUsagePercent', $pb.PbFieldType.KF)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CpuMetrics clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CpuMetrics copyWith(void Function(CpuMetrics) updates) =>
      super.copyWith((message) => updates(message as CpuMetrics)) as CpuMetrics;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CpuMetrics() / CpuMetrics.new instead')
  static CpuMetrics create() => CpuMetrics._();
  static $pb.GeneratedMessage $_createMessage() => CpuMetrics._();
  @$core.override
  CpuMetrics createEmptyInstance() => CpuMetrics._();
  @$core.pragma('dart2js:noInline')
  static CpuMetrics getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CpuMetrics>(CpuMetrics.$_createMessage);
  static CpuMetrics? _defaultInstance;

  @$pb.TagNumber(1)
  $core.double get usagePercent => $_getN(0);
  @$pb.TagNumber(1)
  set usagePercent($core.double value) => $_setFloat(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUsagePercent() => $_has(0);
  @$pb.TagNumber(1)
  void clearUsagePercent() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.double> get logicalCpuUsagePercent => $_getList(1);
}

class MemoryMetrics extends $pb.GeneratedMessage {
  factory MemoryMetrics({
    $fixnum.Int64? totalBytes,
    $fixnum.Int64? availableBytes,
    $fixnum.Int64? usedBytes,
    $fixnum.Int64? swapTotalBytes,
    $fixnum.Int64? swapUsedBytes,
  }) {
    final result = MemoryMetrics._();
    if (totalBytes != null) result.totalBytes = totalBytes;
    if (availableBytes != null) result.availableBytes = availableBytes;
    if (usedBytes != null) result.usedBytes = usedBytes;
    if (swapTotalBytes != null) result.swapTotalBytes = swapTotalBytes;
    if (swapUsedBytes != null) result.swapUsedBytes = swapUsedBytes;
    return result;
  }

  MemoryMetrics._();

  factory MemoryMetrics.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemoryMetrics()..mergeFromBuffer(data, registry);
  factory MemoryMetrics.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemoryMetrics()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MemoryMetrics',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: MemoryMetrics.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'totalBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        2, _omitFieldNames ? '' : 'availableBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'usedBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'swapTotalBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'swapUsedBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemoryMetrics clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemoryMetrics copyWith(void Function(MemoryMetrics) updates) =>
      super.copyWith((message) => updates(message as MemoryMetrics))
          as MemoryMetrics;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MemoryMetrics() / MemoryMetrics.new instead')
  static MemoryMetrics create() => MemoryMetrics._();
  static $pb.GeneratedMessage $_createMessage() => MemoryMetrics._();
  @$core.override
  MemoryMetrics createEmptyInstance() => MemoryMetrics._();
  @$core.pragma('dart2js:noInline')
  static MemoryMetrics getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MemoryMetrics>(
          MemoryMetrics.$_createMessage);
  static MemoryMetrics? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get totalBytes => $_getI64(0);
  @$pb.TagNumber(1)
  set totalBytes($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTotalBytes() => $_has(0);
  @$pb.TagNumber(1)
  void clearTotalBytes() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get availableBytes => $_getI64(1);
  @$pb.TagNumber(2)
  set availableBytes($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAvailableBytes() => $_has(1);
  @$pb.TagNumber(2)
  void clearAvailableBytes() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get usedBytes => $_getI64(2);
  @$pb.TagNumber(3)
  set usedBytes($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUsedBytes() => $_has(2);
  @$pb.TagNumber(3)
  void clearUsedBytes() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get swapTotalBytes => $_getI64(3);
  @$pb.TagNumber(4)
  set swapTotalBytes($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSwapTotalBytes() => $_has(3);
  @$pb.TagNumber(4)
  void clearSwapTotalBytes() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get swapUsedBytes => $_getI64(4);
  @$pb.TagNumber(5)
  set swapUsedBytes($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSwapUsedBytes() => $_has(4);
  @$pb.TagNumber(5)
  void clearSwapUsedBytes() => $_clearField(5);
}

class ProcessMetrics extends $pb.GeneratedMessage {
  factory ProcessMetrics({
    $core.int? pid,
    $core.int? parentPid,
    $core.String? name,
    $core.double? cpuUsagePercent,
    $fixnum.Int64? residentMemoryBytes,
    $fixnum.Int64? startedAtUnixSeconds,
  }) {
    final result = ProcessMetrics._();
    if (pid != null) result.pid = pid;
    if (parentPid != null) result.parentPid = parentPid;
    if (name != null) result.name = name;
    if (cpuUsagePercent != null) result.cpuUsagePercent = cpuUsagePercent;
    if (residentMemoryBytes != null)
      result.residentMemoryBytes = residentMemoryBytes;
    if (startedAtUnixSeconds != null)
      result.startedAtUnixSeconds = startedAtUnixSeconds;
    return result;
  }

  ProcessMetrics._();

  factory ProcessMetrics.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProcessMetrics()..mergeFromBuffer(data, registry);
  factory ProcessMetrics.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProcessMetrics()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProcessMetrics',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: ProcessMetrics.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'pid', fieldType: $pb.PbFieldType.OU3)
    ..aI(2, _omitFieldNames ? '' : 'parentPid', fieldType: $pb.PbFieldType.OU3)
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aD(4, _omitFieldNames ? '' : 'cpuUsagePercent',
        fieldType: $pb.PbFieldType.OF)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'residentMemoryBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        6, _omitFieldNames ? '' : 'startedAtUnixSeconds', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProcessMetrics clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProcessMetrics copyWith(void Function(ProcessMetrics) updates) =>
      super.copyWith((message) => updates(message as ProcessMetrics))
          as ProcessMetrics;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProcessMetrics() / ProcessMetrics.new instead')
  static ProcessMetrics create() => ProcessMetrics._();
  static $pb.GeneratedMessage $_createMessage() => ProcessMetrics._();
  @$core.override
  ProcessMetrics createEmptyInstance() => ProcessMetrics._();
  @$core.pragma('dart2js:noInline')
  static ProcessMetrics getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProcessMetrics>(
          ProcessMetrics.$_createMessage);
  static ProcessMetrics? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get pid => $_getIZ(0);
  @$pb.TagNumber(1)
  set pid($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPid() => $_has(0);
  @$pb.TagNumber(1)
  void clearPid() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get parentPid => $_getIZ(1);
  @$pb.TagNumber(2)
  set parentPid($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasParentPid() => $_has(1);
  @$pb.TagNumber(2)
  void clearParentPid() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  /// 100% is one logical CPU. Multithreaded processes can exceed 100%.
  @$pb.TagNumber(4)
  $core.double get cpuUsagePercent => $_getN(3);
  @$pb.TagNumber(4)
  set cpuUsagePercent($core.double value) => $_setFloat(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCpuUsagePercent() => $_has(3);
  @$pb.TagNumber(4)
  void clearCpuUsagePercent() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get residentMemoryBytes => $_getI64(4);
  @$pb.TagNumber(5)
  set residentMemoryBytes($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasResidentMemoryBytes() => $_has(4);
  @$pb.TagNumber(5)
  void clearResidentMemoryBytes() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get startedAtUnixSeconds => $_getI64(5);
  @$pb.TagNumber(6)
  set startedAtUnixSeconds($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasStartedAtUnixSeconds() => $_has(5);
  @$pb.TagNumber(6)
  void clearStartedAtUnixSeconds() => $_clearField(6);
}

class GpuMetrics extends $pb.GeneratedMessage {
  factory GpuMetrics({
    $core.Iterable<GpuDevice>? devices,
  }) {
    final result = GpuMetrics._();
    if (devices != null) result.devices.addAll(devices);
    return result;
  }

  GpuMetrics._();

  factory GpuMetrics.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuMetrics()..mergeFromBuffer(data, registry);
  factory GpuMetrics.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuMetrics()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GpuMetrics',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: GpuMetrics.$_createMessage)
    ..pPM<GpuDevice>(1, _omitFieldNames ? '' : 'devices',
        subBuilder: GpuDevice.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuMetrics clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuMetrics copyWith(void Function(GpuMetrics) updates) =>
      super.copyWith((message) => updates(message as GpuMetrics)) as GpuMetrics;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GpuMetrics() / GpuMetrics.new instead')
  static GpuMetrics create() => GpuMetrics._();
  static $pb.GeneratedMessage $_createMessage() => GpuMetrics._();
  @$core.override
  GpuMetrics createEmptyInstance() => GpuMetrics._();
  @$core.pragma('dart2js:noInline')
  static GpuMetrics getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GpuMetrics>(GpuMetrics.$_createMessage);
  static GpuMetrics? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<GpuDevice> get devices => $_getList(0);
}

class GpuDevice extends $pb.GeneratedMessage {
  factory GpuDevice({
    $core.String? id,
    $core.String? name,
    $core.double? utilizationPercent,
    $fixnum.Int64? memoryTotalBytes,
    $fixnum.Int64? memoryUsedBytes,
    $core.double? temperatureCelsius,
    $core.double? powerWatts,
    $core.double? fanSpeedPercent,
  }) {
    final result = GpuDevice._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (utilizationPercent != null)
      result.utilizationPercent = utilizationPercent;
    if (memoryTotalBytes != null) result.memoryTotalBytes = memoryTotalBytes;
    if (memoryUsedBytes != null) result.memoryUsedBytes = memoryUsedBytes;
    if (temperatureCelsius != null)
      result.temperatureCelsius = temperatureCelsius;
    if (powerWatts != null) result.powerWatts = powerWatts;
    if (fanSpeedPercent != null) result.fanSpeedPercent = fanSpeedPercent;
    return result;
  }

  GpuDevice._();

  factory GpuDevice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuDevice()..mergeFromBuffer(data, registry);
  factory GpuDevice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuDevice()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GpuDevice',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: GpuDevice.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aD(3, _omitFieldNames ? '' : 'utilizationPercent',
        fieldType: $pb.PbFieldType.OF)
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'memoryTotalBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        5, _omitFieldNames ? '' : 'memoryUsedBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aD(6, _omitFieldNames ? '' : 'temperatureCelsius',
        fieldType: $pb.PbFieldType.OF)
    ..aD(7, _omitFieldNames ? '' : 'powerWatts', fieldType: $pb.PbFieldType.OF)
    ..aD(8, _omitFieldNames ? '' : 'fanSpeedPercent',
        fieldType: $pb.PbFieldType.OF)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuDevice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuDevice copyWith(void Function(GpuDevice) updates) =>
      super.copyWith((message) => updates(message as GpuDevice)) as GpuDevice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GpuDevice() / GpuDevice.new instead')
  static GpuDevice create() => GpuDevice._();
  static $pb.GeneratedMessage $_createMessage() => GpuDevice._();
  @$core.override
  GpuDevice createEmptyInstance() => GpuDevice._();
  @$core.pragma('dart2js:noInline')
  static GpuDevice getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GpuDevice>(GpuDevice.$_createMessage);
  static GpuDevice? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.double get utilizationPercent => $_getN(2);
  @$pb.TagNumber(3)
  set utilizationPercent($core.double value) => $_setFloat(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUtilizationPercent() => $_has(2);
  @$pb.TagNumber(3)
  void clearUtilizationPercent() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get memoryTotalBytes => $_getI64(3);
  @$pb.TagNumber(4)
  set memoryTotalBytes($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMemoryTotalBytes() => $_has(3);
  @$pb.TagNumber(4)
  void clearMemoryTotalBytes() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get memoryUsedBytes => $_getI64(4);
  @$pb.TagNumber(5)
  set memoryUsedBytes($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMemoryUsedBytes() => $_has(4);
  @$pb.TagNumber(5)
  void clearMemoryUsedBytes() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.double get temperatureCelsius => $_getN(5);
  @$pb.TagNumber(6)
  set temperatureCelsius($core.double value) => $_setFloat(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTemperatureCelsius() => $_has(5);
  @$pb.TagNumber(6)
  void clearTemperatureCelsius() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.double get powerWatts => $_getN(6);
  @$pb.TagNumber(7)
  set powerWatts($core.double value) => $_setFloat(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPowerWatts() => $_has(6);
  @$pb.TagNumber(7)
  void clearPowerWatts() => $_clearField(7);

  /// Driver-reported fan speed as a percentage of the maximum.
  @$pb.TagNumber(8)
  $core.double get fanSpeedPercent => $_getN(7);
  @$pb.TagNumber(8)
  set fanSpeedPercent($core.double value) => $_setFloat(7, value);
  @$pb.TagNumber(8)
  $core.bool hasFanSpeedPercent() => $_has(7);
  @$pb.TagNumber(8)
  void clearFanSpeedPercent() => $_clearField(8);
}

class HardwareInfoRequest extends $pb.GeneratedMessage {
  factory HardwareInfoRequest() => HardwareInfoRequest._();

  HardwareInfoRequest._();

  factory HardwareInfoRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HardwareInfoRequest()..mergeFromBuffer(data, registry);
  factory HardwareInfoRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HardwareInfoRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HardwareInfoRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: HardwareInfoRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HardwareInfoRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HardwareInfoRequest copyWith(void Function(HardwareInfoRequest) updates) =>
      super.copyWith((message) => updates(message as HardwareInfoRequest))
          as HardwareInfoRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use HardwareInfoRequest() / HardwareInfoRequest.new instead')
  static HardwareInfoRequest create() => HardwareInfoRequest._();
  static $pb.GeneratedMessage $_createMessage() => HardwareInfoRequest._();
  @$core.override
  HardwareInfoRequest createEmptyInstance() => HardwareInfoRequest._();
  @$core.pragma('dart2js:noInline')
  static HardwareInfoRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<HardwareInfoRequest>(
          HardwareInfoRequest.$_createMessage);
  static HardwareInfoRequest? _defaultInstance;
}

class HardwareInfo extends $pb.GeneratedMessage {
  factory HardwareInfo({
    $core.Iterable<LogicalCpuInfo>? logicalCpus,
    $core.int? physicalCoreCount,
    $fixnum.Int64? totalMemoryBytes,
    GpuInventory? gpus,
    MemoryInventory? memoryModules,
  }) {
    final result = HardwareInfo._();
    if (logicalCpus != null) result.logicalCpus.addAll(logicalCpus);
    if (physicalCoreCount != null) result.physicalCoreCount = physicalCoreCount;
    if (totalMemoryBytes != null) result.totalMemoryBytes = totalMemoryBytes;
    if (gpus != null) result.gpus = gpus;
    if (memoryModules != null) result.memoryModules = memoryModules;
    return result;
  }

  HardwareInfo._();

  factory HardwareInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HardwareInfo()..mergeFromBuffer(data, registry);
  factory HardwareInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HardwareInfo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HardwareInfo',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: HardwareInfo.$_createMessage)
    ..pPM<LogicalCpuInfo>(1, _omitFieldNames ? '' : 'logicalCpus',
        subBuilder: LogicalCpuInfo.$_createMessage)
    ..aI(2, _omitFieldNames ? '' : 'physicalCoreCount',
        fieldType: $pb.PbFieldType.OU3)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'totalMemoryBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOM<GpuInventory>(4, _omitFieldNames ? '' : 'gpus',
        subBuilder: GpuInventory.$_createMessage)
    ..aOM<MemoryInventory>(5, _omitFieldNames ? '' : 'memoryModules',
        subBuilder: MemoryInventory.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HardwareInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HardwareInfo copyWith(void Function(HardwareInfo) updates) =>
      super.copyWith((message) => updates(message as HardwareInfo))
          as HardwareInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HardwareInfo() / HardwareInfo.new instead')
  static HardwareInfo create() => HardwareInfo._();
  static $pb.GeneratedMessage $_createMessage() => HardwareInfo._();
  @$core.override
  HardwareInfo createEmptyInstance() => HardwareInfo._();
  @$core.pragma('dart2js:noInline')
  static HardwareInfo getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HardwareInfo>(
          HardwareInfo.$_createMessage);
  static HardwareInfo? _defaultInstance;

  /// One entry per logical CPU reported by the host.
  @$pb.TagNumber(1)
  $pb.PbList<LogicalCpuInfo> get logicalCpus => $_getList(0);

  @$pb.TagNumber(2)
  $core.int get physicalCoreCount => $_getIZ(1);
  @$pb.TagNumber(2)
  set physicalCoreCount($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPhysicalCoreCount() => $_has(1);
  @$pb.TagNumber(2)
  void clearPhysicalCoreCount() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get totalMemoryBytes => $_getI64(2);
  @$pb.TagNumber(3)
  set totalMemoryBytes($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTotalMemoryBytes() => $_has(2);
  @$pb.TagNumber(3)
  void clearTotalMemoryBytes() => $_clearField(3);

  /// Absent when no inventory provider is available.
  @$pb.TagNumber(4)
  GpuInventory get gpus => $_getN(3);
  @$pb.TagNumber(4)
  set gpus(GpuInventory value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasGpus() => $_has(3);
  @$pb.TagNumber(4)
  void clearGpus() => $_clearField(4);
  @$pb.TagNumber(4)
  GpuInventory ensureGpus() => $_ensure(3);

  @$pb.TagNumber(5)
  MemoryInventory get memoryModules => $_getN(4);
  @$pb.TagNumber(5)
  set memoryModules(MemoryInventory value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasMemoryModules() => $_has(4);
  @$pb.TagNumber(5)
  void clearMemoryModules() => $_clearField(5);
  @$pb.TagNumber(5)
  MemoryInventory ensureMemoryModules() => $_ensure(4);
}

class LogicalCpuInfo extends $pb.GeneratedMessage {
  factory LogicalCpuInfo({
    $core.int? index,
    $core.String? label,
    $core.String? vendor,
    $core.String? model,
  }) {
    final result = LogicalCpuInfo._();
    if (index != null) result.index = index;
    if (label != null) result.label = label;
    if (vendor != null) result.vendor = vendor;
    if (model != null) result.model = model;
    return result;
  }

  LogicalCpuInfo._();

  factory LogicalCpuInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LogicalCpuInfo()..mergeFromBuffer(data, registry);
  factory LogicalCpuInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LogicalCpuInfo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LogicalCpuInfo',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: LogicalCpuInfo.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'index', fieldType: $pb.PbFieldType.OU3)
    ..aOS(2, _omitFieldNames ? '' : 'label')
    ..aOS(3, _omitFieldNames ? '' : 'vendor')
    ..aOS(4, _omitFieldNames ? '' : 'model')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogicalCpuInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogicalCpuInfo copyWith(void Function(LogicalCpuInfo) updates) =>
      super.copyWith((message) => updates(message as LogicalCpuInfo))
          as LogicalCpuInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LogicalCpuInfo() / LogicalCpuInfo.new instead')
  static LogicalCpuInfo create() => LogicalCpuInfo._();
  static $pb.GeneratedMessage $_createMessage() => LogicalCpuInfo._();
  @$core.override
  LogicalCpuInfo createEmptyInstance() => LogicalCpuInfo._();
  @$core.pragma('dart2js:noInline')
  static LogicalCpuInfo getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LogicalCpuInfo>(
          LogicalCpuInfo.$_createMessage);
  static LogicalCpuInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get index => $_getIZ(0);
  @$pb.TagNumber(1)
  set index($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIndex() => $_has(0);
  @$pb.TagNumber(1)
  void clearIndex() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get label => $_getSZ(1);
  @$pb.TagNumber(2)
  set label($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLabel() => $_has(1);
  @$pb.TagNumber(2)
  void clearLabel() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get vendor => $_getSZ(2);
  @$pb.TagNumber(3)
  set vendor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVendor() => $_has(2);
  @$pb.TagNumber(3)
  void clearVendor() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get model => $_getSZ(3);
  @$pb.TagNumber(4)
  set model($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasModel() => $_has(3);
  @$pb.TagNumber(4)
  void clearModel() => $_clearField(4);
}

class GpuInventory extends $pb.GeneratedMessage {
  factory GpuInventory({
    $core.Iterable<GpuInfo>? devices,
  }) {
    final result = GpuInventory._();
    if (devices != null) result.devices.addAll(devices);
    return result;
  }

  GpuInventory._();

  factory GpuInventory.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuInventory()..mergeFromBuffer(data, registry);
  factory GpuInventory.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuInventory()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GpuInventory',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: GpuInventory.$_createMessage)
    ..pPM<GpuInfo>(1, _omitFieldNames ? '' : 'devices',
        subBuilder: GpuInfo.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuInventory clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuInventory copyWith(void Function(GpuInventory) updates) =>
      super.copyWith((message) => updates(message as GpuInventory))
          as GpuInventory;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GpuInventory() / GpuInventory.new instead')
  static GpuInventory create() => GpuInventory._();
  static $pb.GeneratedMessage $_createMessage() => GpuInventory._();
  @$core.override
  GpuInventory createEmptyInstance() => GpuInventory._();
  @$core.pragma('dart2js:noInline')
  static GpuInventory getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GpuInventory>(
          GpuInventory.$_createMessage);
  static GpuInventory? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<GpuInfo> get devices => $_getList(0);
}

class GpuInfo extends $pb.GeneratedMessage {
  factory GpuInfo({
    $core.String? id,
    $core.String? model,
    $core.String? vendor,
    $fixnum.Int64? memoryBytes,
    $core.bool? unifiedMemory,
  }) {
    final result = GpuInfo._();
    if (id != null) result.id = id;
    if (model != null) result.model = model;
    if (vendor != null) result.vendor = vendor;
    if (memoryBytes != null) result.memoryBytes = memoryBytes;
    if (unifiedMemory != null) result.unifiedMemory = unifiedMemory;
    return result;
  }

  GpuInfo._();

  factory GpuInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuInfo()..mergeFromBuffer(data, registry);
  factory GpuInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GpuInfo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GpuInfo',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: GpuInfo.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'model')
    ..aOS(3, _omitFieldNames ? '' : 'vendor')
    ..a<$fixnum.Int64>(
        4, _omitFieldNames ? '' : 'memoryBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(5, _omitFieldNames ? '' : 'unifiedMemory')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GpuInfo copyWith(void Function(GpuInfo) updates) =>
      super.copyWith((message) => updates(message as GpuInfo)) as GpuInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GpuInfo() / GpuInfo.new instead')
  static GpuInfo create() => GpuInfo._();
  static $pb.GeneratedMessage $_createMessage() => GpuInfo._();
  @$core.override
  GpuInfo createEmptyInstance() => GpuInfo._();
  @$core.pragma('dart2js:noInline')
  static GpuInfo getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GpuInfo>(GpuInfo.$_createMessage);
  static GpuInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get model => $_getSZ(1);
  @$pb.TagNumber(2)
  set model($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasModel() => $_has(1);
  @$pb.TagNumber(2)
  void clearModel() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get vendor => $_getSZ(2);
  @$pb.TagNumber(3)
  set vendor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVendor() => $_has(2);
  @$pb.TagNumber(3)
  void clearVendor() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get memoryBytes => $_getI64(3);
  @$pb.TagNumber(4)
  set memoryBytes($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMemoryBytes() => $_has(3);
  @$pb.TagNumber(4)
  void clearMemoryBytes() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get unifiedMemory => $_getBF(4);
  @$pb.TagNumber(5)
  set unifiedMemory($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasUnifiedMemory() => $_has(4);
  @$pb.TagNumber(5)
  void clearUnifiedMemory() => $_clearField(5);
}

class MemoryInventory extends $pb.GeneratedMessage {
  factory MemoryInventory({
    $core.Iterable<MemoryModule>? modules,
  }) {
    final result = MemoryInventory._();
    if (modules != null) result.modules.addAll(modules);
    return result;
  }

  MemoryInventory._();

  factory MemoryInventory.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemoryInventory()..mergeFromBuffer(data, registry);
  factory MemoryInventory.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemoryInventory()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MemoryInventory',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: MemoryInventory.$_createMessage)
    ..pPM<MemoryModule>(1, _omitFieldNames ? '' : 'modules',
        subBuilder: MemoryModule.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemoryInventory clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemoryInventory copyWith(void Function(MemoryInventory) updates) =>
      super.copyWith((message) => updates(message as MemoryInventory))
          as MemoryInventory;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MemoryInventory() / MemoryInventory.new instead')
  static MemoryInventory create() => MemoryInventory._();
  static $pb.GeneratedMessage $_createMessage() => MemoryInventory._();
  @$core.override
  MemoryInventory createEmptyInstance() => MemoryInventory._();
  @$core.pragma('dart2js:noInline')
  static MemoryInventory getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MemoryInventory>(
          MemoryInventory.$_createMessage);
  static MemoryInventory? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<MemoryModule> get modules => $_getList(0);
}

class MemoryModule extends $pb.GeneratedMessage {
  factory MemoryModule({
    $core.String? slot,
    $core.String? model,
    $fixnum.Int64? capacityBytes,
  }) {
    final result = MemoryModule._();
    if (slot != null) result.slot = slot;
    if (model != null) result.model = model;
    if (capacityBytes != null) result.capacityBytes = capacityBytes;
    return result;
  }

  MemoryModule._();

  factory MemoryModule.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemoryModule()..mergeFromBuffer(data, registry);
  factory MemoryModule.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MemoryModule()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MemoryModule',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.monitoring.v1'),
      createEmptyInstance: MemoryModule.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'slot')
    ..aOS(2, _omitFieldNames ? '' : 'model')
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'capacityBytes', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemoryModule clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MemoryModule copyWith(void Function(MemoryModule) updates) =>
      super.copyWith((message) => updates(message as MemoryModule))
          as MemoryModule;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MemoryModule() / MemoryModule.new instead')
  static MemoryModule create() => MemoryModule._();
  static $pb.GeneratedMessage $_createMessage() => MemoryModule._();
  @$core.override
  MemoryModule createEmptyInstance() => MemoryModule._();
  @$core.pragma('dart2js:noInline')
  static MemoryModule getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MemoryModule>(
          MemoryModule.$_createMessage);
  static MemoryModule? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get slot => $_getSZ(0);
  @$pb.TagNumber(1)
  set slot($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSlot() => $_has(0);
  @$pb.TagNumber(1)
  void clearSlot() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get model => $_getSZ(1);
  @$pb.TagNumber(2)
  set model($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasModel() => $_has(1);
  @$pb.TagNumber(2)
  void clearModel() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get capacityBytes => $_getI64(2);
  @$pb.TagNumber(3)
  set capacityBytes($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCapacityBytes() => $_has(2);
  @$pb.TagNumber(3)
  void clearCapacityBytes() => $_clearField(3);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
