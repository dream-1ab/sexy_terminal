// This is a generated file - do not edit.
//
// Generated from filesystem.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'filesystem.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'filesystem.pbenum.dart';

class LocationsRequest extends $pb.GeneratedMessage {
  factory LocationsRequest() => LocationsRequest._();

  LocationsRequest._();

  factory LocationsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LocationsRequest()..mergeFromBuffer(data, registry);
  factory LocationsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LocationsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LocationsRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: LocationsRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LocationsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LocationsRequest copyWith(void Function(LocationsRequest) updates) =>
      super.copyWith((message) => updates(message as LocationsRequest))
          as LocationsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LocationsRequest() / LocationsRequest.new instead')
  static LocationsRequest create() => LocationsRequest._();
  static $pb.GeneratedMessage $_createMessage() => LocationsRequest._();
  @$core.override
  LocationsRequest createEmptyInstance() => LocationsRequest._();
  @$core.pragma('dart2js:noInline')
  static LocationsRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LocationsRequest>(
          LocationsRequest.$_createMessage);
  static LocationsRequest? _defaultInstance;
}

class LocationsResponse extends $pb.GeneratedMessage {
  factory LocationsResponse({
    $core.String? home,
    $core.String? workingDirectory,
  }) {
    final result = LocationsResponse._();
    if (home != null) result.home = home;
    if (workingDirectory != null) result.workingDirectory = workingDirectory;
    return result;
  }

  LocationsResponse._();

  factory LocationsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LocationsResponse()..mergeFromBuffer(data, registry);
  factory LocationsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      LocationsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LocationsResponse',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: LocationsResponse.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'home')
    ..aOS(2, _omitFieldNames ? '' : 'workingDirectory')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LocationsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LocationsResponse copyWith(void Function(LocationsResponse) updates) =>
      super.copyWith((message) => updates(message as LocationsResponse))
          as LocationsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use LocationsResponse() / LocationsResponse.new instead')
  static LocationsResponse create() => LocationsResponse._();
  static $pb.GeneratedMessage $_createMessage() => LocationsResponse._();
  @$core.override
  LocationsResponse createEmptyInstance() => LocationsResponse._();
  @$core.pragma('dart2js:noInline')
  static LocationsResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LocationsResponse>(
          LocationsResponse.$_createMessage);
  static LocationsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get home => $_getSZ(0);
  @$pb.TagNumber(1)
  set home($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHome() => $_has(0);
  @$pb.TagNumber(1)
  void clearHome() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get workingDirectory => $_getSZ(1);
  @$pb.TagNumber(2)
  set workingDirectory($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasWorkingDirectory() => $_has(1);
  @$pb.TagNumber(2)
  void clearWorkingDirectory() => $_clearField(2);
}

class PathRequest extends $pb.GeneratedMessage {
  factory PathRequest({
    $core.String? path,
  }) {
    final result = PathRequest._();
    if (path != null) result.path = path;
    return result;
  }

  PathRequest._();

  factory PathRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PathRequest()..mergeFromBuffer(data, registry);
  factory PathRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PathRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PathRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: PathRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PathRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PathRequest copyWith(void Function(PathRequest) updates) =>
      super.copyWith((message) => updates(message as PathRequest))
          as PathRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PathRequest() / PathRequest.new instead')
  static PathRequest create() => PathRequest._();
  static $pb.GeneratedMessage $_createMessage() => PathRequest._();
  @$core.override
  PathRequest createEmptyInstance() => PathRequest._();
  @$core.pragma('dart2js:noInline')
  static PathRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PathRequest>(
          PathRequest.$_createMessage);
  static PathRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);
}

class FileMetadata extends $pb.GeneratedMessage {
  factory FileMetadata({
    FileKind? kind,
    $fixnum.Int64? size,
    $fixnum.Int64? modifiedUnixMs,
    $core.int? unixMode,
  }) {
    final result = FileMetadata._();
    if (kind != null) result.kind = kind;
    if (size != null) result.size = size;
    if (modifiedUnixMs != null) result.modifiedUnixMs = modifiedUnixMs;
    if (unixMode != null) result.unixMode = unixMode;
    return result;
  }

  FileMetadata._();

  factory FileMetadata.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FileMetadata()..mergeFromBuffer(data, registry);
  factory FileMetadata.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FileMetadata()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FileMetadata',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: FileMetadata.$_createMessage)
    ..aE<FileKind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: FileKind.values)
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'size', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aInt64(3, _omitFieldNames ? '' : 'modifiedUnixMs')
    ..aI(4, _omitFieldNames ? '' : 'unixMode', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FileMetadata clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FileMetadata copyWith(void Function(FileMetadata) updates) =>
      super.copyWith((message) => updates(message as FileMetadata))
          as FileMetadata;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FileMetadata() / FileMetadata.new instead')
  static FileMetadata create() => FileMetadata._();
  static $pb.GeneratedMessage $_createMessage() => FileMetadata._();
  @$core.override
  FileMetadata createEmptyInstance() => FileMetadata._();
  @$core.pragma('dart2js:noInline')
  static FileMetadata getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FileMetadata>(
          FileMetadata.$_createMessage);
  static FileMetadata? _defaultInstance;

  @$pb.TagNumber(1)
  FileKind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(FileKind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get size => $_getI64(1);
  @$pb.TagNumber(2)
  set size($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSize() => $_has(1);
  @$pb.TagNumber(2)
  void clearSize() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get modifiedUnixMs => $_getI64(2);
  @$pb.TagNumber(3)
  set modifiedUnixMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasModifiedUnixMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearModifiedUnixMs() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get unixMode => $_getIZ(3);
  @$pb.TagNumber(4)
  set unixMode($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUnixMode() => $_has(3);
  @$pb.TagNumber(4)
  void clearUnixMode() => $_clearField(4);
}

class DirectoryEntry extends $pb.GeneratedMessage {
  factory DirectoryEntry({
    $core.String? name,
    FileMetadata? metadata,
  }) {
    final result = DirectoryEntry._();
    if (name != null) result.name = name;
    if (metadata != null) result.metadata = metadata;
    return result;
  }

  DirectoryEntry._();

  factory DirectoryEntry.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DirectoryEntry()..mergeFromBuffer(data, registry);
  factory DirectoryEntry.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DirectoryEntry()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DirectoryEntry',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: DirectoryEntry.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOM<FileMetadata>(2, _omitFieldNames ? '' : 'metadata',
        subBuilder: FileMetadata.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DirectoryEntry clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DirectoryEntry copyWith(void Function(DirectoryEntry) updates) =>
      super.copyWith((message) => updates(message as DirectoryEntry))
          as DirectoryEntry;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DirectoryEntry() / DirectoryEntry.new instead')
  static DirectoryEntry create() => DirectoryEntry._();
  static $pb.GeneratedMessage $_createMessage() => DirectoryEntry._();
  @$core.override
  DirectoryEntry createEmptyInstance() => DirectoryEntry._();
  @$core.pragma('dart2js:noInline')
  static DirectoryEntry getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DirectoryEntry>(
          DirectoryEntry.$_createMessage);
  static DirectoryEntry? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  FileMetadata get metadata => $_getN(1);
  @$pb.TagNumber(2)
  set metadata(FileMetadata value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMetadata() => $_has(1);
  @$pb.TagNumber(2)
  void clearMetadata() => $_clearField(2);
  @$pb.TagNumber(2)
  FileMetadata ensureMetadata() => $_ensure(1);
}

class CreateDirectoryRequest extends $pb.GeneratedMessage {
  factory CreateDirectoryRequest({
    $core.String? path,
    $core.bool? parents,
  }) {
    final result = CreateDirectoryRequest._();
    if (path != null) result.path = path;
    if (parents != null) result.parents = parents;
    return result;
  }

  CreateDirectoryRequest._();

  factory CreateDirectoryRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateDirectoryRequest()..mergeFromBuffer(data, registry);
  factory CreateDirectoryRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateDirectoryRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateDirectoryRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: CreateDirectoryRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aOB(2, _omitFieldNames ? '' : 'parents')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateDirectoryRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateDirectoryRequest copyWith(
          void Function(CreateDirectoryRequest) updates) =>
      super.copyWith((message) => updates(message as CreateDirectoryRequest))
          as CreateDirectoryRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateDirectoryRequest() / CreateDirectoryRequest.new instead')
  static CreateDirectoryRequest create() => CreateDirectoryRequest._();
  static $pb.GeneratedMessage $_createMessage() => CreateDirectoryRequest._();
  @$core.override
  CreateDirectoryRequest createEmptyInstance() => CreateDirectoryRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateDirectoryRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateDirectoryRequest>(
          CreateDirectoryRequest.$_createMessage);
  static CreateDirectoryRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get parents => $_getBF(1);
  @$pb.TagNumber(2)
  set parents($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasParents() => $_has(1);
  @$pb.TagNumber(2)
  void clearParents() => $_clearField(2);
}

class CopyRequest extends $pb.GeneratedMessage {
  factory CopyRequest({
    $core.String? source,
    $core.String? destination,
  }) {
    final result = CopyRequest._();
    if (source != null) result.source = source;
    if (destination != null) result.destination = destination;
    return result;
  }

  CopyRequest._();

  factory CopyRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopyRequest()..mergeFromBuffer(data, registry);
  factory CopyRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CopyRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CopyRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: CopyRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'source')
    ..aOS(2, _omitFieldNames ? '' : 'destination')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopyRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CopyRequest copyWith(void Function(CopyRequest) updates) =>
      super.copyWith((message) => updates(message as CopyRequest))
          as CopyRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CopyRequest() / CopyRequest.new instead')
  static CopyRequest create() => CopyRequest._();
  static $pb.GeneratedMessage $_createMessage() => CopyRequest._();
  @$core.override
  CopyRequest createEmptyInstance() => CopyRequest._();
  @$core.pragma('dart2js:noInline')
  static CopyRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CopyRequest>(
          CopyRequest.$_createMessage);
  static CopyRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get source => $_getSZ(0);
  @$pb.TagNumber(1)
  set source($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSource() => $_has(0);
  @$pb.TagNumber(1)
  void clearSource() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get destination => $_getSZ(1);
  @$pb.TagNumber(2)
  set destination($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDestination() => $_has(1);
  @$pb.TagNumber(2)
  void clearDestination() => $_clearField(2);
}

class MoveRequest extends $pb.GeneratedMessage {
  factory MoveRequest({
    $core.String? source,
    $core.String? destination,
    $core.bool? noReplace,
  }) {
    final result = MoveRequest._();
    if (source != null) result.source = source;
    if (destination != null) result.destination = destination;
    if (noReplace != null) result.noReplace = noReplace;
    return result;
  }

  MoveRequest._();

  factory MoveRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MoveRequest()..mergeFromBuffer(data, registry);
  factory MoveRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MoveRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MoveRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: MoveRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'source')
    ..aOS(2, _omitFieldNames ? '' : 'destination')
    ..aOB(3, _omitFieldNames ? '' : 'noReplace')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MoveRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MoveRequest copyWith(void Function(MoveRequest) updates) =>
      super.copyWith((message) => updates(message as MoveRequest))
          as MoveRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MoveRequest() / MoveRequest.new instead')
  static MoveRequest create() => MoveRequest._();
  static $pb.GeneratedMessage $_createMessage() => MoveRequest._();
  @$core.override
  MoveRequest createEmptyInstance() => MoveRequest._();
  @$core.pragma('dart2js:noInline')
  static MoveRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MoveRequest>(
          MoveRequest.$_createMessage);
  static MoveRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get source => $_getSZ(0);
  @$pb.TagNumber(1)
  set source($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSource() => $_has(0);
  @$pb.TagNumber(1)
  void clearSource() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get destination => $_getSZ(1);
  @$pb.TagNumber(2)
  set destination($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDestination() => $_has(1);
  @$pb.TagNumber(2)
  void clearDestination() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get noReplace => $_getBF(2);
  @$pb.TagNumber(3)
  set noReplace($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNoReplace() => $_has(2);
  @$pb.TagNumber(3)
  void clearNoReplace() => $_clearField(3);
}

class RemoveRequest extends $pb.GeneratedMessage {
  factory RemoveRequest({
    $core.String? path,
    $core.bool? recursive,
  }) {
    final result = RemoveRequest._();
    if (path != null) result.path = path;
    if (recursive != null) result.recursive = recursive;
    return result;
  }

  RemoveRequest._();

  factory RemoveRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RemoveRequest()..mergeFromBuffer(data, registry);
  factory RemoveRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RemoveRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RemoveRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: RemoveRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aOB(2, _omitFieldNames ? '' : 'recursive')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RemoveRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RemoveRequest copyWith(void Function(RemoveRequest) updates) =>
      super.copyWith((message) => updates(message as RemoveRequest))
          as RemoveRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RemoveRequest() / RemoveRequest.new instead')
  static RemoveRequest create() => RemoveRequest._();
  static $pb.GeneratedMessage $_createMessage() => RemoveRequest._();
  @$core.override
  RemoveRequest createEmptyInstance() => RemoveRequest._();
  @$core.pragma('dart2js:noInline')
  static RemoveRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RemoveRequest>(
          RemoveRequest.$_createMessage);
  static RemoveRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get recursive => $_getBF(1);
  @$pb.TagNumber(2)
  set recursive($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRecursive() => $_has(1);
  @$pb.TagNumber(2)
  void clearRecursive() => $_clearField(2);
}

class MutationResponse extends $pb.GeneratedMessage {
  factory MutationResponse() => MutationResponse._();

  MutationResponse._();

  factory MutationResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MutationResponse()..mergeFromBuffer(data, registry);
  factory MutationResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MutationResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MutationResponse',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: MutationResponse.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MutationResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MutationResponse copyWith(void Function(MutationResponse) updates) =>
      super.copyWith((message) => updates(message as MutationResponse))
          as MutationResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MutationResponse() / MutationResponse.new instead')
  static MutationResponse create() => MutationResponse._();
  static $pb.GeneratedMessage $_createMessage() => MutationResponse._();
  @$core.override
  MutationResponse createEmptyInstance() => MutationResponse._();
  @$core.pragma('dart2js:noInline')
  static MutationResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MutationResponse>(
          MutationResponse.$_createMessage);
  static MutationResponse? _defaultInstance;
}

class DownloadRequest extends $pb.GeneratedMessage {
  factory DownloadRequest({
    $core.String? path,
    $fixnum.Int64? offset,
    $fixnum.Int64? length,
  }) {
    final result = DownloadRequest._();
    if (path != null) result.path = path;
    if (offset != null) result.offset = offset;
    if (length != null) result.length = length;
    return result;
  }

  DownloadRequest._();

  factory DownloadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadRequest()..mergeFromBuffer(data, registry);
  factory DownloadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DownloadRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: DownloadRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..a<$fixnum.Int64>(2, _omitFieldNames ? '' : 'offset', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'length', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadRequest copyWith(void Function(DownloadRequest) updates) =>
      super.copyWith((message) => updates(message as DownloadRequest))
          as DownloadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DownloadRequest() / DownloadRequest.new instead')
  static DownloadRequest create() => DownloadRequest._();
  static $pb.GeneratedMessage $_createMessage() => DownloadRequest._();
  @$core.override
  DownloadRequest createEmptyInstance() => DownloadRequest._();
  @$core.pragma('dart2js:noInline')
  static DownloadRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DownloadRequest>(
          DownloadRequest.$_createMessage);
  static DownloadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get offset => $_getI64(1);
  @$pb.TagNumber(2)
  set offset($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOffset() => $_has(1);
  @$pb.TagNumber(2)
  void clearOffset() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get length => $_getI64(2);
  @$pb.TagNumber(3)
  set length($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLength() => $_has(2);
  @$pb.TagNumber(3)
  void clearLength() => $_clearField(3);
}

class FileChunk extends $pb.GeneratedMessage {
  factory FileChunk({
    $core.List<$core.int>? data,
    $core.List<$core.int>? sha256,
  }) {
    final result = FileChunk._();
    if (data != null) result.data = data;
    if (sha256 != null) result.sha256 = sha256;
    return result;
  }

  FileChunk._();

  factory FileChunk.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FileChunk()..mergeFromBuffer(data, registry);
  factory FileChunk.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      FileChunk()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FileChunk',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: FileChunk.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'sha256', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FileChunk clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FileChunk copyWith(void Function(FileChunk) updates) =>
      super.copyWith((message) => updates(message as FileChunk)) as FileChunk;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use FileChunk() / FileChunk.new instead')
  static FileChunk create() => FileChunk._();
  static $pb.GeneratedMessage $_createMessage() => FileChunk._();
  @$core.override
  FileChunk createEmptyInstance() => FileChunk._();
  @$core.pragma('dart2js:noInline')
  static FileChunk getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FileChunk>(FileChunk.$_createMessage);
  static FileChunk? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get data => $_getN(0);
  @$pb.TagNumber(1)
  set data($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);

  /// Final message only. Raw 32-byte SHA-256 of the streamed range.
  @$pb.TagNumber(2)
  $core.List<$core.int> get sha256 => $_getN(1);
  @$pb.TagNumber(2)
  set sha256($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSha256() => $_has(1);
  @$pb.TagNumber(2)
  void clearSha256() => $_clearField(2);
}

class UploadHeader extends $pb.GeneratedMessage {
  factory UploadHeader({
    $core.String? path,
    $core.bool? overwrite,
    $fixnum.Int64? size,
    $core.List<$core.int>? sha256,
  }) {
    final result = UploadHeader._();
    if (path != null) result.path = path;
    if (overwrite != null) result.overwrite = overwrite;
    if (size != null) result.size = size;
    if (sha256 != null) result.sha256 = sha256;
    return result;
  }

  UploadHeader._();

  factory UploadHeader.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadHeader()..mergeFromBuffer(data, registry);
  factory UploadHeader.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadHeader()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadHeader',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: UploadHeader.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aOB(2, _omitFieldNames ? '' : 'overwrite')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'size', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'sha256', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadHeader clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadHeader copyWith(void Function(UploadHeader) updates) =>
      super.copyWith((message) => updates(message as UploadHeader))
          as UploadHeader;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadHeader() / UploadHeader.new instead')
  static UploadHeader create() => UploadHeader._();
  static $pb.GeneratedMessage $_createMessage() => UploadHeader._();
  @$core.override
  UploadHeader createEmptyInstance() => UploadHeader._();
  @$core.pragma('dart2js:noInline')
  static UploadHeader getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UploadHeader>(
          UploadHeader.$_createMessage);
  static UploadHeader? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get overwrite => $_getBF(1);
  @$pb.TagNumber(2)
  set overwrite($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOverwrite() => $_has(1);
  @$pb.TagNumber(2)
  void clearOverwrite() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get size => $_getI64(2);
  @$pb.TagNumber(3)
  set size($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSize() => $_has(2);
  @$pb.TagNumber(3)
  void clearSize() => $_clearField(3);

  /// Raw 32-byte SHA-256 of the complete upload.
  @$pb.TagNumber(4)
  $core.List<$core.int> get sha256 => $_getN(3);
  @$pb.TagNumber(4)
  set sha256($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSha256() => $_has(3);
  @$pb.TagNumber(4)
  void clearSha256() => $_clearField(4);
}

enum UploadRequest_Part { header, data, notSet }

class UploadRequest extends $pb.GeneratedMessage {
  factory UploadRequest({
    UploadHeader? header,
    $core.List<$core.int>? data,
  }) {
    final result = UploadRequest._();
    if (header != null) result.header = header;
    if (data != null) result.data = data;
    return result;
  }

  UploadRequest._();

  factory UploadRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadRequest()..mergeFromBuffer(data, registry);
  factory UploadRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadRequest()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, UploadRequest_Part>
      _UploadRequest_PartByTag = {
    1: UploadRequest_Part.header,
    2: UploadRequest_Part.data,
    0: UploadRequest_Part.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: UploadRequest.$_createMessage)
    ..oo(0, [1, 2])
    ..aOM<UploadHeader>(1, _omitFieldNames ? '' : 'header',
        subBuilder: UploadHeader.$_createMessage)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadRequest copyWith(void Function(UploadRequest) updates) =>
      super.copyWith((message) => updates(message as UploadRequest))
          as UploadRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadRequest() / UploadRequest.new instead')
  static UploadRequest create() => UploadRequest._();
  static $pb.GeneratedMessage $_createMessage() => UploadRequest._();
  @$core.override
  UploadRequest createEmptyInstance() => UploadRequest._();
  @$core.pragma('dart2js:noInline')
  static UploadRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UploadRequest>(
          UploadRequest.$_createMessage);
  static UploadRequest? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  UploadRequest_Part whichPart() => _UploadRequest_PartByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  void clearPart() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  UploadHeader get header => $_getN(0);
  @$pb.TagNumber(1)
  set header(UploadHeader value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasHeader() => $_has(0);
  @$pb.TagNumber(1)
  void clearHeader() => $_clearField(1);
  @$pb.TagNumber(1)
  UploadHeader ensureHeader() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.List<$core.int> get data => $_getN(1);
  @$pb.TagNumber(2)
  set data($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasData() => $_has(1);
  @$pb.TagNumber(2)
  void clearData() => $_clearField(2);
}

class UploadResponse extends $pb.GeneratedMessage {
  factory UploadResponse({
    $fixnum.Int64? bytesWritten,
  }) {
    final result = UploadResponse._();
    if (bytesWritten != null) result.bytesWritten = bytesWritten;
    return result;
  }

  UploadResponse._();

  factory UploadResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadResponse()..mergeFromBuffer(data, registry);
  factory UploadResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UploadResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UploadResponse',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sexyterminal.filesystem.v1'),
      createEmptyInstance: UploadResponse.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'bytesWritten', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UploadResponse copyWith(void Function(UploadResponse) updates) =>
      super.copyWith((message) => updates(message as UploadResponse))
          as UploadResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UploadResponse() / UploadResponse.new instead')
  static UploadResponse create() => UploadResponse._();
  static $pb.GeneratedMessage $_createMessage() => UploadResponse._();
  @$core.override
  UploadResponse createEmptyInstance() => UploadResponse._();
  @$core.pragma('dart2js:noInline')
  static UploadResponse getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UploadResponse>(
          UploadResponse.$_createMessage);
  static UploadResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get bytesWritten => $_getI64(0);
  @$pb.TagNumber(1)
  set bytesWritten($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBytesWritten() => $_has(0);
  @$pb.TagNumber(1)
  void clearBytesWritten() => $_clearField(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
