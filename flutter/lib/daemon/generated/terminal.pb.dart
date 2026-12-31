// This is a generated file - do not edit.
//
// Generated from terminal.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'terminal.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'terminal.pbenum.dart';

class Empty extends $pb.GeneratedMessage {
  factory Empty() => Empty._();

  Empty._();

  factory Empty.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Empty()..mergeFromBuffer(data, registry);
  factory Empty.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Empty()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Empty',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: Empty.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Empty clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Empty copyWith(void Function(Empty) updates) =>
      super.copyWith((message) => updates(message as Empty)) as Empty;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Empty() / Empty.new instead')
  static Empty create() => Empty._();
  static $pb.GeneratedMessage $_createMessage() => Empty._();
  @$core.override
  Empty createEmptyInstance() => Empty._();
  @$core.pragma('dart2js:noInline')
  static Empty getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Empty>(Empty.$_createMessage);
  static Empty? _defaultInstance;
}

class DaemonInstallRequest extends $pb.GeneratedMessage {
  factory DaemonInstallRequest({
    $core.String? executable,
  }) {
    final result = DaemonInstallRequest._();
    if (executable != null) result.executable = executable;
    return result;
  }

  DaemonInstallRequest._();

  factory DaemonInstallRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DaemonInstallRequest()..mergeFromBuffer(data, registry);
  factory DaemonInstallRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DaemonInstallRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DaemonInstallRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: DaemonInstallRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'executable')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DaemonInstallRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DaemonInstallRequest copyWith(void Function(DaemonInstallRequest) updates) =>
      super.copyWith((message) => updates(message as DaemonInstallRequest))
          as DaemonInstallRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DaemonInstallRequest() / DaemonInstallRequest.new instead')
  static DaemonInstallRequest create() => DaemonInstallRequest._();
  static $pb.GeneratedMessage $_createMessage() => DaemonInstallRequest._();
  @$core.override
  DaemonInstallRequest createEmptyInstance() => DaemonInstallRequest._();
  @$core.pragma('dart2js:noInline')
  static DaemonInstallRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DaemonInstallRequest>(
          DaemonInstallRequest.$_createMessage);
  static DaemonInstallRequest? _defaultInstance;

  /// Omit to use the serving daemon. An absolute path must have identical bytes.
  @$pb.TagNumber(1)
  $core.String get executable => $_getSZ(0);
  @$pb.TagNumber(1)
  set executable($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasExecutable() => $_has(0);
  @$pb.TagNumber(1)
  void clearExecutable() => $_clearField(1);
}

class DaemonLifecycleStatus extends $pb.GeneratedMessage {
  factory DaemonLifecycleStatus({
    $core.bool? installed,
    $core.String? installedExecutable,
    $core.String? installedVersion,
    $core.bool? startupRegistered,
    $core.String? startupMechanism,
    $core.bool? running,
    $core.String? runningExecutable,
    $core.String? runningVersion,
    $core.String? workspaceConfig,
    $core.String? logPath,
    $core.String? hostOperatingSystem,
    $core.String? hostArchitecture,
  }) {
    final result = DaemonLifecycleStatus._();
    if (installed != null) result.installed = installed;
    if (installedExecutable != null)
      result.installedExecutable = installedExecutable;
    if (installedVersion != null) result.installedVersion = installedVersion;
    if (startupRegistered != null) result.startupRegistered = startupRegistered;
    if (startupMechanism != null) result.startupMechanism = startupMechanism;
    if (running != null) result.running = running;
    if (runningExecutable != null) result.runningExecutable = runningExecutable;
    if (runningVersion != null) result.runningVersion = runningVersion;
    if (workspaceConfig != null) result.workspaceConfig = workspaceConfig;
    if (logPath != null) result.logPath = logPath;
    if (hostOperatingSystem != null)
      result.hostOperatingSystem = hostOperatingSystem;
    if (hostArchitecture != null) result.hostArchitecture = hostArchitecture;
    return result;
  }

  DaemonLifecycleStatus._();

  factory DaemonLifecycleStatus.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DaemonLifecycleStatus()..mergeFromBuffer(data, registry);
  factory DaemonLifecycleStatus.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DaemonLifecycleStatus()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DaemonLifecycleStatus',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: DaemonLifecycleStatus.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'installed')
    ..aOS(2, _omitFieldNames ? '' : 'installedExecutable')
    ..aOS(3, _omitFieldNames ? '' : 'installedVersion')
    ..aOB(4, _omitFieldNames ? '' : 'startupRegistered')
    ..aOS(5, _omitFieldNames ? '' : 'startupMechanism')
    ..aOB(6, _omitFieldNames ? '' : 'running')
    ..aOS(7, _omitFieldNames ? '' : 'runningExecutable')
    ..aOS(8, _omitFieldNames ? '' : 'runningVersion')
    ..aOS(9, _omitFieldNames ? '' : 'workspaceConfig')
    ..aOS(10, _omitFieldNames ? '' : 'logPath')
    ..aOS(11, _omitFieldNames ? '' : 'hostOperatingSystem')
    ..aOS(12, _omitFieldNames ? '' : 'hostArchitecture')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DaemonLifecycleStatus clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DaemonLifecycleStatus copyWith(
          void Function(DaemonLifecycleStatus) updates) =>
      super.copyWith((message) => updates(message as DaemonLifecycleStatus))
          as DaemonLifecycleStatus;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use DaemonLifecycleStatus() / DaemonLifecycleStatus.new instead')
  static DaemonLifecycleStatus create() => DaemonLifecycleStatus._();
  static $pb.GeneratedMessage $_createMessage() => DaemonLifecycleStatus._();
  @$core.override
  DaemonLifecycleStatus createEmptyInstance() => DaemonLifecycleStatus._();
  @$core.pragma('dart2js:noInline')
  static DaemonLifecycleStatus getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DaemonLifecycleStatus>(
          DaemonLifecycleStatus.$_createMessage);
  static DaemonLifecycleStatus? _defaultInstance;

  /// The selected managed binary exists, independently of login registration.
  @$pb.TagNumber(1)
  $core.bool get installed => $_getBF(0);
  @$pb.TagNumber(1)
  set installed($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInstalled() => $_has(0);
  @$pb.TagNumber(1)
  void clearInstalled() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get installedExecutable => $_getSZ(1);
  @$pb.TagNumber(2)
  set installedExecutable($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInstalledExecutable() => $_has(1);
  @$pb.TagNumber(2)
  void clearInstalledExecutable() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get installedVersion => $_getSZ(2);
  @$pb.TagNumber(3)
  set installedVersion($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInstalledVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearInstalledVersion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get startupRegistered => $_getBF(3);
  @$pb.TagNumber(4)
  set startupRegistered($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasStartupRegistered() => $_has(3);
  @$pb.TagNumber(4)
  void clearStartupRegistered() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get startupMechanism => $_getSZ(4);
  @$pb.TagNumber(5)
  set startupMechanism($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasStartupMechanism() => $_has(4);
  @$pb.TagNumber(5)
  void clearStartupMechanism() => $_clearField(5);

  /// During an upgrade the running daemon may differ from the installed one.
  @$pb.TagNumber(6)
  $core.bool get running => $_getBF(5);
  @$pb.TagNumber(6)
  set running($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRunning() => $_has(5);
  @$pb.TagNumber(6)
  void clearRunning() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get runningExecutable => $_getSZ(6);
  @$pb.TagNumber(7)
  set runningExecutable($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRunningExecutable() => $_has(6);
  @$pb.TagNumber(7)
  void clearRunningExecutable() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get runningVersion => $_getSZ(7);
  @$pb.TagNumber(8)
  set runningVersion($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRunningVersion() => $_has(7);
  @$pb.TagNumber(8)
  void clearRunningVersion() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get workspaceConfig => $_getSZ(8);
  @$pb.TagNumber(9)
  set workspaceConfig($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasWorkspaceConfig() => $_has(8);
  @$pb.TagNumber(9)
  void clearWorkspaceConfig() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get logPath => $_getSZ(9);
  @$pb.TagNumber(10)
  set logPath($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasLogPath() => $_has(9);
  @$pb.TagNumber(10)
  void clearLogPath() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get hostOperatingSystem => $_getSZ(10);
  @$pb.TagNumber(11)
  set hostOperatingSystem($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasHostOperatingSystem() => $_has(10);
  @$pb.TagNumber(11)
  void clearHostOperatingSystem() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get hostArchitecture => $_getSZ(11);
  @$pb.TagNumber(12)
  set hostArchitecture($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasHostArchitecture() => $_has(11);
  @$pb.TagNumber(12)
  void clearHostArchitecture() => $_clearField(12);
}

class DaemonStatus extends $pb.GeneratedMessage {
  factory DaemonStatus({
    $core.String? profiles,
    $core.String? version,
    $core.String? executable,
    $core.String? hostname,
    $core.String? operatingSystem,
    $core.String? architecture,
    $core.String? kernelVersion,
    $core.String? workingDirectory,
  }) {
    final result = DaemonStatus._();
    if (profiles != null) result.profiles = profiles;
    if (version != null) result.version = version;
    if (executable != null) result.executable = executable;
    if (hostname != null) result.hostname = hostname;
    if (operatingSystem != null) result.operatingSystem = operatingSystem;
    if (architecture != null) result.architecture = architecture;
    if (kernelVersion != null) result.kernelVersion = kernelVersion;
    if (workingDirectory != null) result.workingDirectory = workingDirectory;
    return result;
  }

  DaemonStatus._();

  factory DaemonStatus.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DaemonStatus()..mergeFromBuffer(data, registry);
  factory DaemonStatus.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DaemonStatus()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DaemonStatus',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: DaemonStatus.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'profiles')
    ..aOS(2, _omitFieldNames ? '' : 'version')
    ..aOS(3, _omitFieldNames ? '' : 'executable')
    ..aOS(4, _omitFieldNames ? '' : 'hostname')
    ..aOS(5, _omitFieldNames ? '' : 'operatingSystem')
    ..aOS(6, _omitFieldNames ? '' : 'architecture')
    ..aOS(7, _omitFieldNames ? '' : 'kernelVersion')
    ..aOS(8, _omitFieldNames ? '' : 'workingDirectory')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DaemonStatus clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DaemonStatus copyWith(void Function(DaemonStatus) updates) =>
      super.copyWith((message) => updates(message as DaemonStatus))
          as DaemonStatus;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DaemonStatus() / DaemonStatus.new instead')
  static DaemonStatus create() => DaemonStatus._();
  static $pb.GeneratedMessage $_createMessage() => DaemonStatus._();
  @$core.override
  DaemonStatus createEmptyInstance() => DaemonStatus._();
  @$core.pragma('dart2js:noInline')
  static DaemonStatus getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DaemonStatus>(
          DaemonStatus.$_createMessage);
  static DaemonStatus? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get profiles => $_getSZ(0);
  @$pb.TagNumber(1)
  set profiles($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProfiles() => $_has(0);
  @$pb.TagNumber(1)
  void clearProfiles() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get version => $_getSZ(1);
  @$pb.TagNumber(2)
  set version($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearVersion() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get executable => $_getSZ(2);
  @$pb.TagNumber(3)
  set executable($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasExecutable() => $_has(2);
  @$pb.TagNumber(3)
  void clearExecutable() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get hostname => $_getSZ(3);
  @$pb.TagNumber(4)
  set hostname($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasHostname() => $_has(3);
  @$pb.TagNumber(4)
  void clearHostname() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get operatingSystem => $_getSZ(4);
  @$pb.TagNumber(5)
  set operatingSystem($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasOperatingSystem() => $_has(4);
  @$pb.TagNumber(5)
  void clearOperatingSystem() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get architecture => $_getSZ(5);
  @$pb.TagNumber(6)
  set architecture($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasArchitecture() => $_has(5);
  @$pb.TagNumber(6)
  void clearArchitecture() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get kernelVersion => $_getSZ(6);
  @$pb.TagNumber(7)
  set kernelVersion($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasKernelVersion() => $_has(6);
  @$pb.TagNumber(7)
  void clearKernelVersion() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get workingDirectory => $_getSZ(7);
  @$pb.TagNumber(8)
  set workingDirectory($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasWorkingDirectory() => $_has(7);
  @$pb.TagNumber(8)
  void clearWorkingDirectory() => $_clearField(8);
}

class SessionRef extends $pb.GeneratedMessage {
  factory SessionRef({
    $core.String? workspace,
    $core.String? name,
  }) {
    final result = SessionRef._();
    if (workspace != null) result.workspace = workspace;
    if (name != null) result.name = name;
    return result;
  }

  SessionRef._();

  factory SessionRef.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionRef()..mergeFromBuffer(data, registry);
  factory SessionRef.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionRef()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SessionRef',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: SessionRef.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'workspace')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionRef clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionRef copyWith(void Function(SessionRef) updates) =>
      super.copyWith((message) => updates(message as SessionRef)) as SessionRef;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SessionRef() / SessionRef.new instead')
  static SessionRef create() => SessionRef._();
  static $pb.GeneratedMessage $_createMessage() => SessionRef._();
  @$core.override
  SessionRef createEmptyInstance() => SessionRef._();
  @$core.pragma('dart2js:noInline')
  static SessionRef getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SessionRef>(SessionRef.$_createMessage);
  static SessionRef? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get workspace => $_getSZ(0);
  @$pb.TagNumber(1)
  set workspace($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasWorkspace() => $_has(0);
  @$pb.TagNumber(1)
  void clearWorkspace() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class RenameSessionRequest extends $pb.GeneratedMessage {
  factory RenameSessionRequest({
    SessionRef? session,
    $core.String? newName,
  }) {
    final result = RenameSessionRequest._();
    if (session != null) result.session = session;
    if (newName != null) result.newName = newName;
    return result;
  }

  RenameSessionRequest._();

  factory RenameSessionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameSessionRequest()..mergeFromBuffer(data, registry);
  factory RenameSessionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameSessionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RenameSessionRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: RenameSessionRequest.$_createMessage)
    ..aOM<SessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: SessionRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'newName')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameSessionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameSessionRequest copyWith(void Function(RenameSessionRequest) updates) =>
      super.copyWith((message) => updates(message as RenameSessionRequest))
          as RenameSessionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RenameSessionRequest() / RenameSessionRequest.new instead')
  static RenameSessionRequest create() => RenameSessionRequest._();
  static $pb.GeneratedMessage $_createMessage() => RenameSessionRequest._();
  @$core.override
  RenameSessionRequest createEmptyInstance() => RenameSessionRequest._();
  @$core.pragma('dart2js:noInline')
  static RenameSessionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RenameSessionRequest>(
          RenameSessionRequest.$_createMessage);
  static RenameSessionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  SessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(SessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  SessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get newName => $_getSZ(1);
  @$pb.TagNumber(2)
  set newName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNewName() => $_has(1);
  @$pb.TagNumber(2)
  void clearNewName() => $_clearField(2);
}

/// A JSON object encoded as UTF-8. Existing profiles default to {}.
class ProfileMetadata extends $pb.GeneratedMessage {
  factory ProfileMetadata({
    $core.String? json,
  }) {
    final result = ProfileMetadata._();
    if (json != null) result.json = json;
    return result;
  }

  ProfileMetadata._();

  factory ProfileMetadata.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileMetadata()..mergeFromBuffer(data, registry);
  factory ProfileMetadata.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileMetadata()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProfileMetadata',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: ProfileMetadata.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'json')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileMetadata clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileMetadata copyWith(void Function(ProfileMetadata) updates) =>
      super.copyWith((message) => updates(message as ProfileMetadata))
          as ProfileMetadata;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProfileMetadata() / ProfileMetadata.new instead')
  static ProfileMetadata create() => ProfileMetadata._();
  static $pb.GeneratedMessage $_createMessage() => ProfileMetadata._();
  @$core.override
  ProfileMetadata createEmptyInstance() => ProfileMetadata._();
  @$core.pragma('dart2js:noInline')
  static ProfileMetadata getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProfileMetadata>(
          ProfileMetadata.$_createMessage);
  static ProfileMetadata? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get json => $_getSZ(0);
  @$pb.TagNumber(1)
  set json($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasJson() => $_has(0);
  @$pb.TagNumber(1)
  void clearJson() => $_clearField(1);
}

/// Each update replaces the complete object. Send {} to clear it.
class UpdateWorkspaceMetadataRequest extends $pb.GeneratedMessage {
  factory UpdateWorkspaceMetadataRequest({
    WorkspaceRef? workspace,
    ProfileMetadata? metadata,
  }) {
    final result = UpdateWorkspaceMetadataRequest._();
    if (workspace != null) result.workspace = workspace;
    if (metadata != null) result.metadata = metadata;
    return result;
  }

  UpdateWorkspaceMetadataRequest._();

  factory UpdateWorkspaceMetadataRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateWorkspaceMetadataRequest()..mergeFromBuffer(data, registry);
  factory UpdateWorkspaceMetadataRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateWorkspaceMetadataRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateWorkspaceMetadataRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: UpdateWorkspaceMetadataRequest.$_createMessage)
    ..aOM<WorkspaceRef>(1, _omitFieldNames ? '' : 'workspace',
        subBuilder: WorkspaceRef.$_createMessage)
    ..aOM<ProfileMetadata>(2, _omitFieldNames ? '' : 'metadata',
        subBuilder: ProfileMetadata.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateWorkspaceMetadataRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateWorkspaceMetadataRequest copyWith(
          void Function(UpdateWorkspaceMetadataRequest) updates) =>
      super.copyWith(
              (message) => updates(message as UpdateWorkspaceMetadataRequest))
          as UpdateWorkspaceMetadataRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateWorkspaceMetadataRequest() / UpdateWorkspaceMetadataRequest.new instead')
  static UpdateWorkspaceMetadataRequest create() =>
      UpdateWorkspaceMetadataRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      UpdateWorkspaceMetadataRequest._();
  @$core.override
  UpdateWorkspaceMetadataRequest createEmptyInstance() =>
      UpdateWorkspaceMetadataRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateWorkspaceMetadataRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateWorkspaceMetadataRequest>(
          UpdateWorkspaceMetadataRequest.$_createMessage);
  static UpdateWorkspaceMetadataRequest? _defaultInstance;

  @$pb.TagNumber(1)
  WorkspaceRef get workspace => $_getN(0);
  @$pb.TagNumber(1)
  set workspace(WorkspaceRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasWorkspace() => $_has(0);
  @$pb.TagNumber(1)
  void clearWorkspace() => $_clearField(1);
  @$pb.TagNumber(1)
  WorkspaceRef ensureWorkspace() => $_ensure(0);

  @$pb.TagNumber(2)
  ProfileMetadata get metadata => $_getN(1);
  @$pb.TagNumber(2)
  set metadata(ProfileMetadata value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMetadata() => $_has(1);
  @$pb.TagNumber(2)
  void clearMetadata() => $_clearField(2);
  @$pb.TagNumber(2)
  ProfileMetadata ensureMetadata() => $_ensure(1);
}

class UpdateSessionMetadataRequest extends $pb.GeneratedMessage {
  factory UpdateSessionMetadataRequest({
    SessionRef? session,
    ProfileMetadata? metadata,
  }) {
    final result = UpdateSessionMetadataRequest._();
    if (session != null) result.session = session;
    if (metadata != null) result.metadata = metadata;
    return result;
  }

  UpdateSessionMetadataRequest._();

  factory UpdateSessionMetadataRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateSessionMetadataRequest()..mergeFromBuffer(data, registry);
  factory UpdateSessionMetadataRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateSessionMetadataRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateSessionMetadataRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: UpdateSessionMetadataRequest.$_createMessage)
    ..aOM<SessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: SessionRef.$_createMessage)
    ..aOM<ProfileMetadata>(2, _omitFieldNames ? '' : 'metadata',
        subBuilder: ProfileMetadata.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateSessionMetadataRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateSessionMetadataRequest copyWith(
          void Function(UpdateSessionMetadataRequest) updates) =>
      super.copyWith(
              (message) => updates(message as UpdateSessionMetadataRequest))
          as UpdateSessionMetadataRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use UpdateSessionMetadataRequest() / UpdateSessionMetadataRequest.new instead')
  static UpdateSessionMetadataRequest create() =>
      UpdateSessionMetadataRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      UpdateSessionMetadataRequest._();
  @$core.override
  UpdateSessionMetadataRequest createEmptyInstance() =>
      UpdateSessionMetadataRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateSessionMetadataRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UpdateSessionMetadataRequest>(
          UpdateSessionMetadataRequest.$_createMessage);
  static UpdateSessionMetadataRequest? _defaultInstance;

  @$pb.TagNumber(1)
  SessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(SessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  SessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  ProfileMetadata get metadata => $_getN(1);
  @$pb.TagNumber(2)
  set metadata(ProfileMetadata value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMetadata() => $_has(1);
  @$pb.TagNumber(2)
  void clearMetadata() => $_clearField(2);
  @$pb.TagNumber(2)
  ProfileMetadata ensureMetadata() => $_ensure(1);
}

class SessionInfo extends $pb.GeneratedMessage {
  factory SessionInfo({
    SessionRef? session,
    $core.String? id,
    $core.bool? running,
    ProfileMetadata? metadata,
  }) {
    final result = SessionInfo._();
    if (session != null) result.session = session;
    if (id != null) result.id = id;
    if (running != null) result.running = running;
    if (metadata != null) result.metadata = metadata;
    return result;
  }

  SessionInfo._();

  factory SessionInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionInfo()..mergeFromBuffer(data, registry);
  factory SessionInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionInfo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SessionInfo',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: SessionInfo.$_createMessage)
    ..aOM<SessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: SessionRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'id')
    ..aOB(3, _omitFieldNames ? '' : 'running')
    ..aOM<ProfileMetadata>(4, _omitFieldNames ? '' : 'metadata',
        subBuilder: ProfileMetadata.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionInfo copyWith(void Function(SessionInfo) updates) =>
      super.copyWith((message) => updates(message as SessionInfo))
          as SessionInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SessionInfo() / SessionInfo.new instead')
  static SessionInfo create() => SessionInfo._();
  static $pb.GeneratedMessage $_createMessage() => SessionInfo._();
  @$core.override
  SessionInfo createEmptyInstance() => SessionInfo._();
  @$core.pragma('dart2js:noInline')
  static SessionInfo getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SessionInfo>(
          SessionInfo.$_createMessage);
  static SessionInfo? _defaultInstance;

  @$pb.TagNumber(1)
  SessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(SessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  SessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get id => $_getSZ(1);
  @$pb.TagNumber(2)
  set id($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasId() => $_has(1);
  @$pb.TagNumber(2)
  void clearId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get running => $_getBF(2);
  @$pb.TagNumber(3)
  set running($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRunning() => $_has(2);
  @$pb.TagNumber(3)
  void clearRunning() => $_clearField(3);

  @$pb.TagNumber(4)
  ProfileMetadata get metadata => $_getN(3);
  @$pb.TagNumber(4)
  set metadata(ProfileMetadata value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasMetadata() => $_has(3);
  @$pb.TagNumber(4)
  void clearMetadata() => $_clearField(4);
  @$pb.TagNumber(4)
  ProfileMetadata ensureMetadata() => $_ensure(3);
}

class SessionList extends $pb.GeneratedMessage {
  factory SessionList({
    $core.Iterable<SessionInfo>? sessions,
    $core.Iterable<$core.String>? workspaces,
    $core.Iterable<$core.MapEntry<$core.String, ProfileMetadata>>?
        workspaceMetadata,
  }) {
    final result = SessionList._();
    if (sessions != null) result.sessions.addAll(sessions);
    if (workspaces != null) result.workspaces.addAll(workspaces);
    if (workspaceMetadata != null)
      result.workspaceMetadata.addEntries(workspaceMetadata);
    return result;
  }

  SessionList._();

  factory SessionList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionList()..mergeFromBuffer(data, registry);
  factory SessionList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionList()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SessionList',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: SessionList.$_createMessage)
    ..pPM<SessionInfo>(1, _omitFieldNames ? '' : 'sessions',
        subBuilder: SessionInfo.$_createMessage)
    ..pPS(2, _omitFieldNames ? '' : 'workspaces')
    ..m<$core.String, ProfileMetadata>(
        3, _omitFieldNames ? '' : 'workspaceMetadata',
        entryClassName: 'SessionList.WorkspaceMetadataEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OM,
        valueCreator: ProfileMetadata.$_createMessage,
        valueDefaultOrMaker: ProfileMetadata.getDefault,
        packageName: const $pb.PackageName('sexyterminal.v1'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionList copyWith(void Function(SessionList) updates) =>
      super.copyWith((message) => updates(message as SessionList))
          as SessionList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SessionList() / SessionList.new instead')
  static SessionList create() => SessionList._();
  static $pb.GeneratedMessage $_createMessage() => SessionList._();
  @$core.override
  SessionList createEmptyInstance() => SessionList._();
  @$core.pragma('dart2js:noInline')
  static SessionList getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SessionList>(
          SessionList.$_createMessage);
  static SessionList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<SessionInfo> get sessions => $_getList(0);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get workspaces => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, ProfileMetadata> get workspaceMetadata => $_getMap(2);
}

class CreateSession extends $pb.GeneratedMessage {
  factory CreateSession({
    SessionRef? session,
    $core.String? program,
    $core.Iterable<$core.String>? args,
  }) {
    final result = CreateSession._();
    if (session != null) result.session = session;
    if (program != null) result.program = program;
    if (args != null) result.args.addAll(args);
    return result;
  }

  CreateSession._();

  factory CreateSession.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateSession()..mergeFromBuffer(data, registry);
  factory CreateSession.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateSession()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateSession',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: CreateSession.$_createMessage)
    ..aOM<SessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: SessionRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'program')
    ..pPS(3, _omitFieldNames ? '' : 'args')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateSession clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateSession copyWith(void Function(CreateSession) updates) =>
      super.copyWith((message) => updates(message as CreateSession))
          as CreateSession;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CreateSession() / CreateSession.new instead')
  static CreateSession create() => CreateSession._();
  static $pb.GeneratedMessage $_createMessage() => CreateSession._();
  @$core.override
  CreateSession createEmptyInstance() => CreateSession._();
  @$core.pragma('dart2js:noInline')
  static CreateSession getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CreateSession>(
          CreateSession.$_createMessage);
  static CreateSession? _defaultInstance;

  @$pb.TagNumber(1)
  SessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(SessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  SessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get program => $_getSZ(1);
  @$pb.TagNumber(2)
  set program($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProgram() => $_has(1);
  @$pb.TagNumber(2)
  void clearProgram() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get args => $_getList(2);
}

enum AttachRequest_Request { session, text, protocolBytes, resize, key, notSet }

class AttachRequest extends $pb.GeneratedMessage {
  factory AttachRequest({
    SessionRef? session,
    $core.String? text,
    $core.List<$core.int>? protocolBytes,
    Size? resize,
    Key? key,
    $core.bool? fullBuffers,
  }) {
    final result = AttachRequest._();
    if (session != null) result.session = session;
    if (text != null) result.text = text;
    if (protocolBytes != null) result.protocolBytes = protocolBytes;
    if (resize != null) result.resize = resize;
    if (key != null) result.key = key;
    if (fullBuffers != null) result.fullBuffers = fullBuffers;
    return result;
  }

  AttachRequest._();

  factory AttachRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttachRequest()..mergeFromBuffer(data, registry);
  factory AttachRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AttachRequest()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, AttachRequest_Request>
      _AttachRequest_RequestByTag = {
    1: AttachRequest_Request.session,
    2: AttachRequest_Request.text,
    3: AttachRequest_Request.protocolBytes,
    4: AttachRequest_Request.resize,
    5: AttachRequest_Request.key,
    0: AttachRequest_Request.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AttachRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: AttachRequest.$_createMessage)
    ..oo(0, [1, 2, 3, 4, 5])
    ..aOM<SessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: SessionRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'text')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'protocolBytes', $pb.PbFieldType.OY)
    ..aOM<Size>(4, _omitFieldNames ? '' : 'resize',
        subBuilder: Size.$_createMessage)
    ..aOM<Key>(5, _omitFieldNames ? '' : 'key', subBuilder: Key.$_createMessage)
    ..aOB(6, _omitFieldNames ? '' : 'fullBuffers')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttachRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AttachRequest copyWith(void Function(AttachRequest) updates) =>
      super.copyWith((message) => updates(message as AttachRequest))
          as AttachRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AttachRequest() / AttachRequest.new instead')
  static AttachRequest create() => AttachRequest._();
  static $pb.GeneratedMessage $_createMessage() => AttachRequest._();
  @$core.override
  AttachRequest createEmptyInstance() => AttachRequest._();
  @$core.pragma('dart2js:noInline')
  static AttachRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AttachRequest>(
          AttachRequest.$_createMessage);
  static AttachRequest? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  AttachRequest_Request whichRequest() =>
      _AttachRequest_RequestByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  void clearRequest() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  SessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(SessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  SessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get text => $_getSZ(1);
  @$pb.TagNumber(2)
  set text($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasText() => $_has(1);
  @$pb.TagNumber(2)
  void clearText() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.List<$core.int> get protocolBytes => $_getN(2);
  @$pb.TagNumber(3)
  set protocolBytes($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasProtocolBytes() => $_has(2);
  @$pb.TagNumber(3)
  void clearProtocolBytes() => $_clearField(3);

  @$pb.TagNumber(4)
  Size get resize => $_getN(3);
  @$pb.TagNumber(4)
  set resize(Size value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasResize() => $_has(3);
  @$pb.TagNumber(4)
  void clearResize() => $_clearField(4);
  @$pb.TagNumber(4)
  Size ensureResize() => $_ensure(3);

  @$pb.TagNumber(5)
  Key get key => $_getN(4);
  @$pb.TagNumber(5)
  set key(Key value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasKey() => $_has(4);
  @$pb.TagNumber(5)
  void clearKey() => $_clearField(5);
  @$pb.TagNumber(5)
  Key ensureKey() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.bool get fullBuffers => $_getBF(5);
  @$pb.TagNumber(6)
  set fullBuffers($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasFullBuffers() => $_has(5);
  @$pb.TagNumber(6)
  void clearFullBuffers() => $_clearField(6);
}

class Key extends $pb.GeneratedMessage {
  factory Key({
    Key_Kind? kind,
    $core.String? character,
    $core.bool? shift,
    $core.bool? alt,
    $core.bool? ctrl,
  }) {
    final result = Key._();
    if (kind != null) result.kind = kind;
    if (character != null) result.character = character;
    if (shift != null) result.shift = shift;
    if (alt != null) result.alt = alt;
    if (ctrl != null) result.ctrl = ctrl;
    return result;
  }

  Key._();

  factory Key.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Key()..mergeFromBuffer(data, registry);
  factory Key.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Key()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Key',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: Key.$_createMessage)
    ..aE<Key_Kind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: Key_Kind.values)
    ..aOS(2, _omitFieldNames ? '' : 'character')
    ..aOB(3, _omitFieldNames ? '' : 'shift')
    ..aOB(4, _omitFieldNames ? '' : 'alt')
    ..aOB(5, _omitFieldNames ? '' : 'ctrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Key clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Key copyWith(void Function(Key) updates) =>
      super.copyWith((message) => updates(message as Key)) as Key;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Key() / Key.new instead')
  static Key create() => Key._();
  static $pb.GeneratedMessage $_createMessage() => Key._();
  @$core.override
  Key createEmptyInstance() => Key._();
  @$core.pragma('dart2js:noInline')
  static Key getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Key>(Key.$_createMessage);
  static Key? _defaultInstance;

  @$pb.TagNumber(1)
  Key_Kind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(Key_Kind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get character => $_getSZ(1);
  @$pb.TagNumber(2)
  set character($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCharacter() => $_has(1);
  @$pb.TagNumber(2)
  void clearCharacter() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get shift => $_getBF(2);
  @$pb.TagNumber(3)
  set shift($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasShift() => $_has(2);
  @$pb.TagNumber(3)
  void clearShift() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get alt => $_getBF(3);
  @$pb.TagNumber(4)
  set alt($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAlt() => $_has(3);
  @$pb.TagNumber(4)
  void clearAlt() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get ctrl => $_getBF(4);
  @$pb.TagNumber(5)
  set ctrl($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCtrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearCtrl() => $_clearField(5);
}

class Size extends $pb.GeneratedMessage {
  factory Size({
    $core.int? cols,
    $core.int? rows,
  }) {
    final result = Size._();
    if (cols != null) result.cols = cols;
    if (rows != null) result.rows = rows;
    return result;
  }

  Size._();

  factory Size.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Size()..mergeFromBuffer(data, registry);
  factory Size.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Size()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Size',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: Size.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'cols', fieldType: $pb.PbFieldType.OU3)
    ..aI(2, _omitFieldNames ? '' : 'rows', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Size clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Size copyWith(void Function(Size) updates) =>
      super.copyWith((message) => updates(message as Size)) as Size;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Size() / Size.new instead')
  static Size create() => Size._();
  static $pb.GeneratedMessage $_createMessage() => Size._();
  @$core.override
  Size createEmptyInstance() => Size._();
  @$core.pragma('dart2js:noInline')
  static Size getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Size>(Size.$_createMessage);
  static Size? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get cols => $_getIZ(0);
  @$pb.TagNumber(1)
  set cols($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCols() => $_has(0);
  @$pb.TagNumber(1)
  void clearCols() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get rows => $_getIZ(1);
  @$pb.TagNumber(2)
  set rows($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRows() => $_has(1);
  @$pb.TagNumber(2)
  void clearRows() => $_clearField(2);
}

enum Color_Value { indexed, rgb, notSet }

class Color extends $pb.GeneratedMessage {
  factory Color({
    $core.int? indexed,
    $core.int? rgb,
  }) {
    final result = Color._();
    if (indexed != null) result.indexed = indexed;
    if (rgb != null) result.rgb = rgb;
    return result;
  }

  Color._();

  factory Color.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Color()..mergeFromBuffer(data, registry);
  factory Color.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Color()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, Color_Value> _Color_ValueByTag = {
    1: Color_Value.indexed,
    2: Color_Value.rgb,
    0: Color_Value.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Color',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: Color.$_createMessage)
    ..oo(0, [1, 2])
    ..aI(1, _omitFieldNames ? '' : 'indexed', fieldType: $pb.PbFieldType.OU3)
    ..aI(2, _omitFieldNames ? '' : 'rgb', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Color clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Color copyWith(void Function(Color) updates) =>
      super.copyWith((message) => updates(message as Color)) as Color;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Color() / Color.new instead')
  static Color create() => Color._();
  static $pb.GeneratedMessage $_createMessage() => Color._();
  @$core.override
  Color createEmptyInstance() => Color._();
  @$core.pragma('dart2js:noInline')
  static Color getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Color>(Color.$_createMessage);
  static Color? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  Color_Value whichValue() => _Color_ValueByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  void clearValue() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.int get indexed => $_getIZ(0);
  @$pb.TagNumber(1)
  set indexed($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIndexed() => $_has(0);
  @$pb.TagNumber(1)
  void clearIndexed() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get rgb => $_getIZ(1);
  @$pb.TagNumber(2)
  set rgb($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRgb() => $_has(1);
  @$pb.TagNumber(2)
  void clearRgb() => $_clearField(2);
}

class Cell extends $pb.GeneratedMessage {
  factory Cell({
    $core.String? text,
    Color? foreground,
    Color? background,
    $core.bool? bold,
    $core.bool? italic,
    $core.bool? underline,
    $core.bool? inverse,
    $core.bool? wide,
    $core.bool? continuation,
  }) {
    final result = Cell._();
    if (text != null) result.text = text;
    if (foreground != null) result.foreground = foreground;
    if (background != null) result.background = background;
    if (bold != null) result.bold = bold;
    if (italic != null) result.italic = italic;
    if (underline != null) result.underline = underline;
    if (inverse != null) result.inverse = inverse;
    if (wide != null) result.wide = wide;
    if (continuation != null) result.continuation = continuation;
    return result;
  }

  Cell._();

  factory Cell.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Cell()..mergeFromBuffer(data, registry);
  factory Cell.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Cell()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Cell',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: Cell.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..aOM<Color>(2, _omitFieldNames ? '' : 'foreground',
        subBuilder: Color.$_createMessage)
    ..aOM<Color>(3, _omitFieldNames ? '' : 'background',
        subBuilder: Color.$_createMessage)
    ..aOB(4, _omitFieldNames ? '' : 'bold')
    ..aOB(5, _omitFieldNames ? '' : 'italic')
    ..aOB(6, _omitFieldNames ? '' : 'underline')
    ..aOB(7, _omitFieldNames ? '' : 'inverse')
    ..aOB(8, _omitFieldNames ? '' : 'wide')
    ..aOB(9, _omitFieldNames ? '' : 'continuation')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Cell clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Cell copyWith(void Function(Cell) updates) =>
      super.copyWith((message) => updates(message as Cell)) as Cell;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Cell() / Cell.new instead')
  static Cell create() => Cell._();
  static $pb.GeneratedMessage $_createMessage() => Cell._();
  @$core.override
  Cell createEmptyInstance() => Cell._();
  @$core.pragma('dart2js:noInline')
  static Cell getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Cell>(Cell.$_createMessage);
  static Cell? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  @$pb.TagNumber(2)
  Color get foreground => $_getN(1);
  @$pb.TagNumber(2)
  set foreground(Color value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasForeground() => $_has(1);
  @$pb.TagNumber(2)
  void clearForeground() => $_clearField(2);
  @$pb.TagNumber(2)
  Color ensureForeground() => $_ensure(1);

  @$pb.TagNumber(3)
  Color get background => $_getN(2);
  @$pb.TagNumber(3)
  set background(Color value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasBackground() => $_has(2);
  @$pb.TagNumber(3)
  void clearBackground() => $_clearField(3);
  @$pb.TagNumber(3)
  Color ensureBackground() => $_ensure(2);

  @$pb.TagNumber(4)
  $core.bool get bold => $_getBF(3);
  @$pb.TagNumber(4)
  set bold($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBold() => $_has(3);
  @$pb.TagNumber(4)
  void clearBold() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get italic => $_getBF(4);
  @$pb.TagNumber(5)
  set italic($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasItalic() => $_has(4);
  @$pb.TagNumber(5)
  void clearItalic() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get underline => $_getBF(5);
  @$pb.TagNumber(6)
  set underline($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasUnderline() => $_has(5);
  @$pb.TagNumber(6)
  void clearUnderline() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get inverse => $_getBF(6);
  @$pb.TagNumber(7)
  set inverse($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasInverse() => $_has(6);
  @$pb.TagNumber(7)
  void clearInverse() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get wide => $_getBF(7);
  @$pb.TagNumber(8)
  set wide($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasWide() => $_has(7);
  @$pb.TagNumber(8)
  void clearWide() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get continuation => $_getBF(8);
  @$pb.TagNumber(9)
  set continuation($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasContinuation() => $_has(8);
  @$pb.TagNumber(9)
  void clearContinuation() => $_clearField(9);
}

class Row extends $pb.GeneratedMessage {
  factory Row({
    $core.int? index,
    $core.Iterable<Cell>? cells,
  }) {
    final result = Row._();
    if (index != null) result.index = index;
    if (cells != null) result.cells.addAll(cells);
    return result;
  }

  Row._();

  factory Row.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Row()..mergeFromBuffer(data, registry);
  factory Row.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Row()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Row',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: Row.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'index', fieldType: $pb.PbFieldType.OU3)
    ..pPM<Cell>(2, _omitFieldNames ? '' : 'cells',
        subBuilder: Cell.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Row clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Row copyWith(void Function(Row) updates) =>
      super.copyWith((message) => updates(message as Row)) as Row;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Row() / Row.new instead')
  static Row create() => Row._();
  static $pb.GeneratedMessage $_createMessage() => Row._();
  @$core.override
  Row createEmptyInstance() => Row._();
  @$core.pragma('dart2js:noInline')
  static Row getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Row>(Row.$_createMessage);
  static Row? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get index => $_getIZ(0);
  @$pb.TagNumber(1)
  set index($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIndex() => $_has(0);
  @$pb.TagNumber(1)
  void clearIndex() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<Cell> get cells => $_getList(1);
}

class Cursor extends $pb.GeneratedMessage {
  factory Cursor({
    $core.int? row,
    $core.int? col,
    $core.bool? hidden,
  }) {
    final result = Cursor._();
    if (row != null) result.row = row;
    if (col != null) result.col = col;
    if (hidden != null) result.hidden = hidden;
    return result;
  }

  Cursor._();

  factory Cursor.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Cursor()..mergeFromBuffer(data, registry);
  factory Cursor.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Cursor()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Cursor',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: Cursor.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'row', fieldType: $pb.PbFieldType.OU3)
    ..aI(2, _omitFieldNames ? '' : 'col', fieldType: $pb.PbFieldType.OU3)
    ..aOB(3, _omitFieldNames ? '' : 'hidden')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Cursor clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Cursor copyWith(void Function(Cursor) updates) =>
      super.copyWith((message) => updates(message as Cursor)) as Cursor;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Cursor() / Cursor.new instead')
  static Cursor create() => Cursor._();
  static $pb.GeneratedMessage $_createMessage() => Cursor._();
  @$core.override
  Cursor createEmptyInstance() => Cursor._();
  @$core.pragma('dart2js:noInline')
  static Cursor getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Cursor>(Cursor.$_createMessage);
  static Cursor? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get row => $_getIZ(0);
  @$pb.TagNumber(1)
  set row($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRow() => $_has(0);
  @$pb.TagNumber(1)
  void clearRow() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get col => $_getIZ(1);
  @$pb.TagNumber(2)
  set col($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCol() => $_has(1);
  @$pb.TagNumber(2)
  void clearCol() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get hidden => $_getBF(2);
  @$pb.TagNumber(3)
  set hidden($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHidden() => $_has(2);
  @$pb.TagNumber(3)
  void clearHidden() => $_clearField(3);
}

class ScreenUpdate extends $pb.GeneratedMessage {
  factory ScreenUpdate({
    $fixnum.Int64? generation,
    $fixnum.Int64? revision,
    $fixnum.Int64? baseRevision,
    Size? size,
    $core.Iterable<Row>? rows,
    Cursor? cursor,
    $core.bool? alternateScreen,
    BufferChunk? bufferChunk,
    $core.int? retainedHistoryRows,
    $core.int? historyDrop,
    Cursor? primaryCursor,
    Cursor? alternateCursor,
    MouseMode? mouseMode,
    MouseEncoding? mouseEncoding,
  }) {
    final result = ScreenUpdate._();
    if (generation != null) result.generation = generation;
    if (revision != null) result.revision = revision;
    if (baseRevision != null) result.baseRevision = baseRevision;
    if (size != null) result.size = size;
    if (rows != null) result.rows.addAll(rows);
    if (cursor != null) result.cursor = cursor;
    if (alternateScreen != null) result.alternateScreen = alternateScreen;
    if (bufferChunk != null) result.bufferChunk = bufferChunk;
    if (retainedHistoryRows != null)
      result.retainedHistoryRows = retainedHistoryRows;
    if (historyDrop != null) result.historyDrop = historyDrop;
    if (primaryCursor != null) result.primaryCursor = primaryCursor;
    if (alternateCursor != null) result.alternateCursor = alternateCursor;
    if (mouseMode != null) result.mouseMode = mouseMode;
    if (mouseEncoding != null) result.mouseEncoding = mouseEncoding;
    return result;
  }

  ScreenUpdate._();

  factory ScreenUpdate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ScreenUpdate()..mergeFromBuffer(data, registry);
  factory ScreenUpdate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ScreenUpdate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ScreenUpdate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: ScreenUpdate.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'generation', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        2, _omitFieldNames ? '' : 'revision', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'baseRevision', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOM<Size>(4, _omitFieldNames ? '' : 'size',
        subBuilder: Size.$_createMessage)
    ..pPM<Row>(5, _omitFieldNames ? '' : 'rows',
        subBuilder: Row.$_createMessage)
    ..aOM<Cursor>(6, _omitFieldNames ? '' : 'cursor',
        subBuilder: Cursor.$_createMessage)
    ..aOB(7, _omitFieldNames ? '' : 'alternateScreen')
    ..aOM<BufferChunk>(8, _omitFieldNames ? '' : 'bufferChunk',
        subBuilder: BufferChunk.$_createMessage)
    ..aI(9, _omitFieldNames ? '' : 'retainedHistoryRows',
        fieldType: $pb.PbFieldType.OU3)
    ..aI(10, _omitFieldNames ? '' : 'historyDrop',
        fieldType: $pb.PbFieldType.OU3)
    ..aOM<Cursor>(11, _omitFieldNames ? '' : 'primaryCursor',
        subBuilder: Cursor.$_createMessage)
    ..aOM<Cursor>(12, _omitFieldNames ? '' : 'alternateCursor',
        subBuilder: Cursor.$_createMessage)
    ..aE<MouseMode>(13, _omitFieldNames ? '' : 'mouseMode',
        enumValues: MouseMode.values)
    ..aE<MouseEncoding>(14, _omitFieldNames ? '' : 'mouseEncoding',
        enumValues: MouseEncoding.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ScreenUpdate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ScreenUpdate copyWith(void Function(ScreenUpdate) updates) =>
      super.copyWith((message) => updates(message as ScreenUpdate))
          as ScreenUpdate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ScreenUpdate() / ScreenUpdate.new instead')
  static ScreenUpdate create() => ScreenUpdate._();
  static $pb.GeneratedMessage $_createMessage() => ScreenUpdate._();
  @$core.override
  ScreenUpdate createEmptyInstance() => ScreenUpdate._();
  @$core.pragma('dart2js:noInline')
  static ScreenUpdate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ScreenUpdate>(
          ScreenUpdate.$_createMessage);
  static ScreenUpdate? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get generation => $_getI64(0);
  @$pb.TagNumber(1)
  set generation($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGeneration() => $_has(0);
  @$pb.TagNumber(1)
  void clearGeneration() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get revision => $_getI64(1);
  @$pb.TagNumber(2)
  set revision($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRevision() => $_has(1);
  @$pb.TagNumber(2)
  void clearRevision() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get baseRevision => $_getI64(2);
  @$pb.TagNumber(3)
  set baseRevision($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBaseRevision() => $_has(2);
  @$pb.TagNumber(3)
  void clearBaseRevision() => $_clearField(3);

  @$pb.TagNumber(4)
  Size get size => $_getN(3);
  @$pb.TagNumber(4)
  set size(Size value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);
  @$pb.TagNumber(4)
  Size ensureSize() => $_ensure(3);

  @$pb.TagNumber(5)
  $pb.PbList<Row> get rows => $_getList(4);

  @$pb.TagNumber(6)
  Cursor get cursor => $_getN(5);
  @$pb.TagNumber(6)
  set cursor(Cursor value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasCursor() => $_has(5);
  @$pb.TagNumber(6)
  void clearCursor() => $_clearField(6);
  @$pb.TagNumber(6)
  Cursor ensureCursor() => $_ensure(5);

  @$pb.TagNumber(7)
  $core.bool get alternateScreen => $_getBF(6);
  @$pb.TagNumber(7)
  set alternateScreen($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAlternateScreen() => $_has(6);
  @$pb.TagNumber(7)
  void clearAlternateScreen() => $_clearField(7);

  /// Buffer chunks precede the snapshot or patch they belong to.
  @$pb.TagNumber(8)
  BufferChunk get bufferChunk => $_getN(7);
  @$pb.TagNumber(8)
  set bufferChunk(BufferChunk value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasBufferChunk() => $_has(7);
  @$pb.TagNumber(8)
  void clearBufferChunk() => $_clearField(8);
  @$pb.TagNumber(8)
  BufferChunk ensureBufferChunk() => $_ensure(7);

  @$pb.TagNumber(9)
  $core.int get retainedHistoryRows => $_getIZ(8);
  @$pb.TagNumber(9)
  set retainedHistoryRows($core.int value) => $_setUnsignedInt32(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRetainedHistoryRows() => $_has(8);
  @$pb.TagNumber(9)
  void clearRetainedHistoryRows() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.int get historyDrop => $_getIZ(9);
  @$pb.TagNumber(10)
  set historyDrop($core.int value) => $_setUnsignedInt32(9, value);
  @$pb.TagNumber(10)
  $core.bool hasHistoryDrop() => $_has(9);
  @$pb.TagNumber(10)
  void clearHistoryDrop() => $_clearField(10);

  @$pb.TagNumber(11)
  Cursor get primaryCursor => $_getN(10);
  @$pb.TagNumber(11)
  set primaryCursor(Cursor value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasPrimaryCursor() => $_has(10);
  @$pb.TagNumber(11)
  void clearPrimaryCursor() => $_clearField(11);
  @$pb.TagNumber(11)
  Cursor ensurePrimaryCursor() => $_ensure(10);

  @$pb.TagNumber(12)
  Cursor get alternateCursor => $_getN(11);
  @$pb.TagNumber(12)
  set alternateCursor(Cursor value) => $_setField(12, value);
  @$pb.TagNumber(12)
  $core.bool hasAlternateCursor() => $_has(11);
  @$pb.TagNumber(12)
  void clearAlternateCursor() => $_clearField(12);
  @$pb.TagNumber(12)
  Cursor ensureAlternateCursor() => $_ensure(11);

  @$pb.TagNumber(13)
  MouseMode get mouseMode => $_getN(12);
  @$pb.TagNumber(13)
  set mouseMode(MouseMode value) => $_setField(13, value);
  @$pb.TagNumber(13)
  $core.bool hasMouseMode() => $_has(12);
  @$pb.TagNumber(13)
  void clearMouseMode() => $_clearField(13);

  @$pb.TagNumber(14)
  MouseEncoding get mouseEncoding => $_getN(13);
  @$pb.TagNumber(14)
  set mouseEncoding(MouseEncoding value) => $_setField(14, value);
  @$pb.TagNumber(14)
  $core.bool hasMouseEncoding() => $_has(13);
  @$pb.TagNumber(14)
  void clearMouseEncoding() => $_clearField(14);
}

class SessionSettings extends $pb.GeneratedMessage {
  factory SessionSettings({
    SessionRef? session,
    $core.String? program,
    $core.Iterable<$core.String>? args,
    $core.String? workingDirectory,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? environment,
    $core.Iterable<$core.String>? startupInput,
    $core.bool? autoStart,
    SessionSettings_Restart? restart,
    $fixnum.Int64? delayMs,
  }) {
    final result = SessionSettings._();
    if (session != null) result.session = session;
    if (program != null) result.program = program;
    if (args != null) result.args.addAll(args);
    if (workingDirectory != null) result.workingDirectory = workingDirectory;
    if (environment != null) result.environment.addEntries(environment);
    if (startupInput != null) result.startupInput.addAll(startupInput);
    if (autoStart != null) result.autoStart = autoStart;
    if (restart != null) result.restart = restart;
    if (delayMs != null) result.delayMs = delayMs;
    return result;
  }

  SessionSettings._();

  factory SessionSettings.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionSettings()..mergeFromBuffer(data, registry);
  factory SessionSettings.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionSettings()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SessionSettings',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: SessionSettings.$_createMessage)
    ..aOM<SessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: SessionRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'program')
    ..pPS(3, _omitFieldNames ? '' : 'args')
    ..aOS(4, _omitFieldNames ? '' : 'workingDirectory')
    ..m<$core.String, $core.String>(5, _omitFieldNames ? '' : 'environment',
        entryClassName: 'SessionSettings.EnvironmentEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('sexyterminal.v1'))
    ..pPS(6, _omitFieldNames ? '' : 'startupInput')
    ..aOB(7, _omitFieldNames ? '' : 'autoStart')
    ..aE<SessionSettings_Restart>(8, _omitFieldNames ? '' : 'restart',
        enumValues: SessionSettings_Restart.values)
    ..a<$fixnum.Int64>(9, _omitFieldNames ? '' : 'delayMs', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionSettings clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionSettings copyWith(void Function(SessionSettings) updates) =>
      super.copyWith((message) => updates(message as SessionSettings))
          as SessionSettings;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SessionSettings() / SessionSettings.new instead')
  static SessionSettings create() => SessionSettings._();
  static $pb.GeneratedMessage $_createMessage() => SessionSettings._();
  @$core.override
  SessionSettings createEmptyInstance() => SessionSettings._();
  @$core.pragma('dart2js:noInline')
  static SessionSettings getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SessionSettings>(
          SessionSettings.$_createMessage);
  static SessionSettings? _defaultInstance;

  @$pb.TagNumber(1)
  SessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(SessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  SessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get program => $_getSZ(1);
  @$pb.TagNumber(2)
  set program($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProgram() => $_has(1);
  @$pb.TagNumber(2)
  void clearProgram() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get args => $_getList(2);

  @$pb.TagNumber(4)
  $core.String get workingDirectory => $_getSZ(3);
  @$pb.TagNumber(4)
  set workingDirectory($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasWorkingDirectory() => $_has(3);
  @$pb.TagNumber(4)
  void clearWorkingDirectory() => $_clearField(4);

  @$pb.TagNumber(5)
  $pb.PbMap<$core.String, $core.String> get environment => $_getMap(4);

  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get startupInput => $_getList(5);

  @$pb.TagNumber(7)
  $core.bool get autoStart => $_getBF(6);
  @$pb.TagNumber(7)
  set autoStart($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAutoStart() => $_has(6);
  @$pb.TagNumber(7)
  void clearAutoStart() => $_clearField(7);

  @$pb.TagNumber(8)
  SessionSettings_Restart get restart => $_getN(7);
  @$pb.TagNumber(8)
  set restart(SessionSettings_Restart value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasRestart() => $_has(7);
  @$pb.TagNumber(8)
  void clearRestart() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get delayMs => $_getI64(8);
  @$pb.TagNumber(9)
  set delayMs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasDelayMs() => $_has(8);
  @$pb.TagNumber(9)
  void clearDelayMs() => $_clearField(9);
}

/// Offsets count backwards from the live screen. Rows are returned oldest first.
class ScrollbackRequest extends $pb.GeneratedMessage {
  factory ScrollbackRequest({
    SessionRef? session,
    $core.int? offset,
    $core.int? limit,
  }) {
    final result = ScrollbackRequest._();
    if (session != null) result.session = session;
    if (offset != null) result.offset = offset;
    if (limit != null) result.limit = limit;
    return result;
  }

  ScrollbackRequest._();

  factory ScrollbackRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ScrollbackRequest()..mergeFromBuffer(data, registry);
  factory ScrollbackRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ScrollbackRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ScrollbackRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: ScrollbackRequest.$_createMessage)
    ..aOM<SessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: SessionRef.$_createMessage)
    ..aI(2, _omitFieldNames ? '' : 'offset', fieldType: $pb.PbFieldType.OU3)
    ..aI(3, _omitFieldNames ? '' : 'limit', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ScrollbackRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ScrollbackRequest copyWith(void Function(ScrollbackRequest) updates) =>
      super.copyWith((message) => updates(message as ScrollbackRequest))
          as ScrollbackRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ScrollbackRequest() / ScrollbackRequest.new instead')
  static ScrollbackRequest create() => ScrollbackRequest._();
  static $pb.GeneratedMessage $_createMessage() => ScrollbackRequest._();
  @$core.override
  ScrollbackRequest createEmptyInstance() => ScrollbackRequest._();
  @$core.pragma('dart2js:noInline')
  static ScrollbackRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ScrollbackRequest>(
          ScrollbackRequest.$_createMessage);
  static ScrollbackRequest? _defaultInstance;

  @$pb.TagNumber(1)
  SessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(SessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  SessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.int get offset => $_getIZ(1);
  @$pb.TagNumber(2)
  set offset($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOffset() => $_has(1);
  @$pb.TagNumber(2)
  void clearOffset() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get limit => $_getIZ(2);
  @$pb.TagNumber(3)
  set limit($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearLimit() => $_clearField(3);
}

class ScrollbackPage extends $pb.GeneratedMessage {
  factory ScrollbackPage({
    $core.Iterable<Row>? rows,
    $core.int? totalRows,
    $core.int? nextOffset,
  }) {
    final result = ScrollbackPage._();
    if (rows != null) result.rows.addAll(rows);
    if (totalRows != null) result.totalRows = totalRows;
    if (nextOffset != null) result.nextOffset = nextOffset;
    return result;
  }

  ScrollbackPage._();

  factory ScrollbackPage.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ScrollbackPage()..mergeFromBuffer(data, registry);
  factory ScrollbackPage.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ScrollbackPage()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ScrollbackPage',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: ScrollbackPage.$_createMessage)
    ..pPM<Row>(1, _omitFieldNames ? '' : 'rows',
        subBuilder: Row.$_createMessage)
    ..aI(2, _omitFieldNames ? '' : 'totalRows', fieldType: $pb.PbFieldType.OU3)
    ..aI(3, _omitFieldNames ? '' : 'nextOffset', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ScrollbackPage clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ScrollbackPage copyWith(void Function(ScrollbackPage) updates) =>
      super.copyWith((message) => updates(message as ScrollbackPage))
          as ScrollbackPage;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ScrollbackPage() / ScrollbackPage.new instead')
  static ScrollbackPage create() => ScrollbackPage._();
  static $pb.GeneratedMessage $_createMessage() => ScrollbackPage._();
  @$core.override
  ScrollbackPage createEmptyInstance() => ScrollbackPage._();
  @$core.pragma('dart2js:noInline')
  static ScrollbackPage getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ScrollbackPage>(
          ScrollbackPage.$_createMessage);
  static ScrollbackPage? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Row> get rows => $_getList(0);

  @$pb.TagNumber(2)
  $core.int get totalRows => $_getIZ(1);
  @$pb.TagNumber(2)
  set totalRows($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTotalRows() => $_has(1);
  @$pb.TagNumber(2)
  void clearTotalRows() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get nextOffset => $_getIZ(2);
  @$pb.TagNumber(3)
  set nextOffset($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNextOffset() => $_has(2);
  @$pb.TagNumber(3)
  void clearNextOffset() => $_clearField(3);
}

class BufferChunk extends $pb.GeneratedMessage {
  factory BufferChunk({
    $core.bool? alternate,
    $core.Iterable<Row>? rows,
  }) {
    final result = BufferChunk._();
    if (alternate != null) result.alternate = alternate;
    if (rows != null) result.rows.addAll(rows);
    return result;
  }

  BufferChunk._();

  factory BufferChunk.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BufferChunk()..mergeFromBuffer(data, registry);
  factory BufferChunk.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      BufferChunk()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'BufferChunk',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: BufferChunk.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'alternate')
    ..pPM<Row>(2, _omitFieldNames ? '' : 'rows',
        subBuilder: Row.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BufferChunk clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  BufferChunk copyWith(void Function(BufferChunk) updates) =>
      super.copyWith((message) => updates(message as BufferChunk))
          as BufferChunk;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use BufferChunk() / BufferChunk.new instead')
  static BufferChunk create() => BufferChunk._();
  static $pb.GeneratedMessage $_createMessage() => BufferChunk._();
  @$core.override
  BufferChunk createEmptyInstance() => BufferChunk._();
  @$core.pragma('dart2js:noInline')
  static BufferChunk getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<BufferChunk>(
          BufferChunk.$_createMessage);
  static BufferChunk? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get alternate => $_getBF(0);
  @$pb.TagNumber(1)
  set alternate($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAlternate() => $_has(0);
  @$pb.TagNumber(1)
  void clearAlternate() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<Row> get rows => $_getList(1);
}

class WorkspaceRef extends $pb.GeneratedMessage {
  factory WorkspaceRef({
    $core.String? name,
  }) {
    final result = WorkspaceRef._();
    if (name != null) result.name = name;
    return result;
  }

  WorkspaceRef._();

  factory WorkspaceRef.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkspaceRef()..mergeFromBuffer(data, registry);
  factory WorkspaceRef.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkspaceRef()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WorkspaceRef',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: WorkspaceRef.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkspaceRef clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkspaceRef copyWith(void Function(WorkspaceRef) updates) =>
      super.copyWith((message) => updates(message as WorkspaceRef))
          as WorkspaceRef;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WorkspaceRef() / WorkspaceRef.new instead')
  static WorkspaceRef create() => WorkspaceRef._();
  static $pb.GeneratedMessage $_createMessage() => WorkspaceRef._();
  @$core.override
  WorkspaceRef createEmptyInstance() => WorkspaceRef._();
  @$core.pragma('dart2js:noInline')
  static WorkspaceRef getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WorkspaceRef>(
          WorkspaceRef.$_createMessage);
  static WorkspaceRef? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);
}

class RenameWorkspaceRequest extends $pb.GeneratedMessage {
  factory RenameWorkspaceRequest({
    $core.String? name,
    $core.String? newName,
  }) {
    final result = RenameWorkspaceRequest._();
    if (name != null) result.name = name;
    if (newName != null) result.newName = newName;
    return result;
  }

  RenameWorkspaceRequest._();

  factory RenameWorkspaceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameWorkspaceRequest()..mergeFromBuffer(data, registry);
  factory RenameWorkspaceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RenameWorkspaceRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RenameWorkspaceRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: RenameWorkspaceRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'newName')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameWorkspaceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RenameWorkspaceRequest copyWith(
          void Function(RenameWorkspaceRequest) updates) =>
      super.copyWith((message) => updates(message as RenameWorkspaceRequest))
          as RenameWorkspaceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use RenameWorkspaceRequest() / RenameWorkspaceRequest.new instead')
  static RenameWorkspaceRequest create() => RenameWorkspaceRequest._();
  static $pb.GeneratedMessage $_createMessage() => RenameWorkspaceRequest._();
  @$core.override
  RenameWorkspaceRequest createEmptyInstance() => RenameWorkspaceRequest._();
  @$core.pragma('dart2js:noInline')
  static RenameWorkspaceRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RenameWorkspaceRequest>(
          RenameWorkspaceRequest.$_createMessage);
  static RenameWorkspaceRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get newName => $_getSZ(1);
  @$pb.TagNumber(2)
  set newName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNewName() => $_has(1);
  @$pb.TagNumber(2)
  void clearNewName() => $_clearField(2);
}

/// Notices invalidate cached state. Scope fields are optional hints; revisions may skip.
class ChangeNotice extends $pb.GeneratedMessage {
  factory ChangeNotice({
    $fixnum.Int64? revision,
    $core.String? workspace,
    $core.String? session,
  }) {
    final result = ChangeNotice._();
    if (revision != null) result.revision = revision;
    if (workspace != null) result.workspace = workspace;
    if (session != null) result.session = session;
    return result;
  }

  ChangeNotice._();

  factory ChangeNotice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChangeNotice()..mergeFromBuffer(data, registry);
  factory ChangeNotice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ChangeNotice()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChangeNotice',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.v1'),
      createEmptyInstance: ChangeNotice.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'revision', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOS(2, _omitFieldNames ? '' : 'workspace')
    ..aOS(3, _omitFieldNames ? '' : 'session')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangeNotice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangeNotice copyWith(void Function(ChangeNotice) updates) =>
      super.copyWith((message) => updates(message as ChangeNotice))
          as ChangeNotice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ChangeNotice() / ChangeNotice.new instead')
  static ChangeNotice create() => ChangeNotice._();
  static $pb.GeneratedMessage $_createMessage() => ChangeNotice._();
  @$core.override
  ChangeNotice createEmptyInstance() => ChangeNotice._();
  @$core.pragma('dart2js:noInline')
  static ChangeNotice getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChangeNotice>(
          ChangeNotice.$_createMessage);
  static ChangeNotice? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get revision => $_getI64(0);
  @$pb.TagNumber(1)
  set revision($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRevision() => $_has(0);
  @$pb.TagNumber(1)
  void clearRevision() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get workspace => $_getSZ(1);
  @$pb.TagNumber(2)
  set workspace($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasWorkspace() => $_has(1);
  @$pb.TagNumber(2)
  void clearWorkspace() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get session => $_getSZ(2);
  @$pb.TagNumber(3)
  set session($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSession() => $_has(2);
  @$pb.TagNumber(3)
  void clearSession() => $_clearField(3);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
