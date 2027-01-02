// This is a generated file - do not edit.
//
// Generated from acp.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'acp.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'acp.pbenum.dart';

class AgentSessionRef extends $pb.GeneratedMessage {
  factory AgentSessionRef({
    $core.String? agentId,
    $core.String? sessionId,
    $core.String? workingDirectory,
  }) {
    final result = AgentSessionRef._();
    if (agentId != null) result.agentId = agentId;
    if (sessionId != null) result.sessionId = sessionId;
    if (workingDirectory != null) result.workingDirectory = workingDirectory;
    return result;
  }

  AgentSessionRef._();

  factory AgentSessionRef.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AgentSessionRef()..mergeFromBuffer(data, registry);
  factory AgentSessionRef.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AgentSessionRef()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AgentSessionRef',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: AgentSessionRef.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'agentId')
    ..aOS(2, _omitFieldNames ? '' : 'sessionId')
    ..aOS(3, _omitFieldNames ? '' : 'workingDirectory')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AgentSessionRef clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AgentSessionRef copyWith(void Function(AgentSessionRef) updates) =>
      super.copyWith((message) => updates(message as AgentSessionRef))
          as AgentSessionRef;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AgentSessionRef() / AgentSessionRef.new instead')
  static AgentSessionRef create() => AgentSessionRef._();
  static $pb.GeneratedMessage $_createMessage() => AgentSessionRef._();
  @$core.override
  AgentSessionRef createEmptyInstance() => AgentSessionRef._();
  @$core.pragma('dart2js:noInline')
  static AgentSessionRef getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AgentSessionRef>(
          AgentSessionRef.$_createMessage);
  static AgentSessionRef? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get agentId => $_getSZ(0);
  @$pb.TagNumber(1)
  set agentId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAgentId() => $_has(0);
  @$pb.TagNumber(1)
  void clearAgentId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get sessionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set sessionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSessionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSessionId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get workingDirectory => $_getSZ(2);
  @$pb.TagNumber(3)
  set workingDirectory($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasWorkingDirectory() => $_has(2);
  @$pb.TagNumber(3)
  void clearWorkingDirectory() => $_clearField(3);
}

enum ForkAgentSessionResponse_Outcome { session, unsupportedReason, notSet }

class ForkAgentSessionResponse extends $pb.GeneratedMessage {
  factory ForkAgentSessionResponse({
    AgentSessionRef? session,
    $core.String? unsupportedReason,
  }) {
    final result = ForkAgentSessionResponse._();
    if (session != null) result.session = session;
    if (unsupportedReason != null) result.unsupportedReason = unsupportedReason;
    return result;
  }

  ForkAgentSessionResponse._();

  factory ForkAgentSessionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ForkAgentSessionResponse()..mergeFromBuffer(data, registry);
  factory ForkAgentSessionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ForkAgentSessionResponse()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, ForkAgentSessionResponse_Outcome>
      _ForkAgentSessionResponse_OutcomeByTag = {
    1: ForkAgentSessionResponse_Outcome.session,
    2: ForkAgentSessionResponse_Outcome.unsupportedReason,
    0: ForkAgentSessionResponse_Outcome.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ForkAgentSessionResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ForkAgentSessionResponse.$_createMessage)
    ..oo(0, [1, 2])
    ..aOM<AgentSessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: AgentSessionRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'unsupportedReason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ForkAgentSessionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ForkAgentSessionResponse copyWith(
          void Function(ForkAgentSessionResponse) updates) =>
      super.copyWith((message) => updates(message as ForkAgentSessionResponse))
          as ForkAgentSessionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ForkAgentSessionResponse() / ForkAgentSessionResponse.new instead')
  static ForkAgentSessionResponse create() => ForkAgentSessionResponse._();
  static $pb.GeneratedMessage $_createMessage() => ForkAgentSessionResponse._();
  @$core.override
  ForkAgentSessionResponse createEmptyInstance() =>
      ForkAgentSessionResponse._();
  @$core.pragma('dart2js:noInline')
  static ForkAgentSessionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ForkAgentSessionResponse>(
          ForkAgentSessionResponse.$_createMessage);
  static ForkAgentSessionResponse? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  ForkAgentSessionResponse_Outcome whichOutcome() =>
      _ForkAgentSessionResponse_OutcomeByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  void clearOutcome() => $_clearField($_whichOneof(0));

  /// The agent-owned fork is saved and can be explicitly started.
  @$pb.TagNumber(1)
  AgentSessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(AgentSessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  AgentSessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get unsupportedReason => $_getSZ(1);
  @$pb.TagNumber(2)
  set unsupportedReason($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUnsupportedReason() => $_has(1);
  @$pb.TagNumber(2)
  void clearUnsupportedReason() => $_clearField(2);
}

class ListAgentSessionsRequest extends $pb.GeneratedMessage {
  factory ListAgentSessionsRequest({
    $core.String? agentId,
    $core.String? workingDirectory,
    $core.String? cursor,
  }) {
    final result = ListAgentSessionsRequest._();
    if (agentId != null) result.agentId = agentId;
    if (workingDirectory != null) result.workingDirectory = workingDirectory;
    if (cursor != null) result.cursor = cursor;
    return result;
  }

  ListAgentSessionsRequest._();

  factory ListAgentSessionsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentSessionsRequest()..mergeFromBuffer(data, registry);
  factory ListAgentSessionsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentSessionsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListAgentSessionsRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListAgentSessionsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'agentId')
    ..aOS(2, _omitFieldNames ? '' : 'workingDirectory')
    ..aOS(3, _omitFieldNames ? '' : 'cursor')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentSessionsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentSessionsRequest copyWith(
          void Function(ListAgentSessionsRequest) updates) =>
      super.copyWith((message) => updates(message as ListAgentSessionsRequest))
          as ListAgentSessionsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListAgentSessionsRequest() / ListAgentSessionsRequest.new instead')
  static ListAgentSessionsRequest create() => ListAgentSessionsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListAgentSessionsRequest._();
  @$core.override
  ListAgentSessionsRequest createEmptyInstance() =>
      ListAgentSessionsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListAgentSessionsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListAgentSessionsRequest>(
          ListAgentSessionsRequest.$_createMessage);
  static ListAgentSessionsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get agentId => $_getSZ(0);
  @$pb.TagNumber(1)
  set agentId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAgentId() => $_has(0);
  @$pb.TagNumber(1)
  void clearAgentId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get workingDirectory => $_getSZ(1);
  @$pb.TagNumber(2)
  set workingDirectory($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasWorkingDirectory() => $_has(1);
  @$pb.TagNumber(2)
  void clearWorkingDirectory() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get cursor => $_getSZ(2);
  @$pb.TagNumber(3)
  set cursor($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCursor() => $_has(2);
  @$pb.TagNumber(3)
  void clearCursor() => $_clearField(3);
}

class AgentSessionInfo extends $pb.GeneratedMessage {
  factory AgentSessionInfo({
    AgentSessionRef? session,
    $core.String? title,
    $core.String? updatedAt,
    Conversation? conversation,
  }) {
    final result = AgentSessionInfo._();
    if (session != null) result.session = session;
    if (title != null) result.title = title;
    if (updatedAt != null) result.updatedAt = updatedAt;
    if (conversation != null) result.conversation = conversation;
    return result;
  }

  AgentSessionInfo._();

  factory AgentSessionInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AgentSessionInfo()..mergeFromBuffer(data, registry);
  factory AgentSessionInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AgentSessionInfo()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AgentSessionInfo',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: AgentSessionInfo.$_createMessage)
    ..aOM<AgentSessionRef>(1, _omitFieldNames ? '' : 'session',
        subBuilder: AgentSessionRef.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'title')
    ..aOS(3, _omitFieldNames ? '' : 'updatedAt')
    ..aOM<Conversation>(4, _omitFieldNames ? '' : 'conversation',
        subBuilder: Conversation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AgentSessionInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AgentSessionInfo copyWith(void Function(AgentSessionInfo) updates) =>
      super.copyWith((message) => updates(message as AgentSessionInfo))
          as AgentSessionInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use AgentSessionInfo() / AgentSessionInfo.new instead')
  static AgentSessionInfo create() => AgentSessionInfo._();
  static $pb.GeneratedMessage $_createMessage() => AgentSessionInfo._();
  @$core.override
  AgentSessionInfo createEmptyInstance() => AgentSessionInfo._();
  @$core.pragma('dart2js:noInline')
  static AgentSessionInfo getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AgentSessionInfo>(
          AgentSessionInfo.$_createMessage);
  static AgentSessionInfo? _defaultInstance;

  @$pb.TagNumber(1)
  AgentSessionRef get session => $_getN(0);
  @$pb.TagNumber(1)
  set session(AgentSessionRef value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSession() => $_has(0);
  @$pb.TagNumber(1)
  void clearSession() => $_clearField(1);
  @$pb.TagNumber(1)
  AgentSessionRef ensureSession() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get title => $_getSZ(1);
  @$pb.TagNumber(2)
  set title($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTitle() => $_has(1);
  @$pb.TagNumber(2)
  void clearTitle() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get updatedAt => $_getSZ(2);
  @$pb.TagNumber(3)
  set updatedAt($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUpdatedAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearUpdatedAt() => $_clearField(3);

  @$pb.TagNumber(4)
  Conversation get conversation => $_getN(3);
  @$pb.TagNumber(4)
  set conversation(Conversation value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasConversation() => $_has(3);
  @$pb.TagNumber(4)
  void clearConversation() => $_clearField(4);
  @$pb.TagNumber(4)
  Conversation ensureConversation() => $_ensure(3);
}

class ListAgentSessionsResponse extends $pb.GeneratedMessage {
  factory ListAgentSessionsResponse({
    $core.Iterable<AgentSessionInfo>? sessions,
    $core.String? nextCursor,
  }) {
    final result = ListAgentSessionsResponse._();
    if (sessions != null) result.sessions.addAll(sessions);
    if (nextCursor != null) result.nextCursor = nextCursor;
    return result;
  }

  ListAgentSessionsResponse._();

  factory ListAgentSessionsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentSessionsResponse()..mergeFromBuffer(data, registry);
  factory ListAgentSessionsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentSessionsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListAgentSessionsResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListAgentSessionsResponse.$_createMessage)
    ..pPM<AgentSessionInfo>(1, _omitFieldNames ? '' : 'sessions',
        subBuilder: AgentSessionInfo.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'nextCursor')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentSessionsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentSessionsResponse copyWith(
          void Function(ListAgentSessionsResponse) updates) =>
      super.copyWith((message) => updates(message as ListAgentSessionsResponse))
          as ListAgentSessionsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListAgentSessionsResponse() / ListAgentSessionsResponse.new instead')
  static ListAgentSessionsResponse create() => ListAgentSessionsResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListAgentSessionsResponse._();
  @$core.override
  ListAgentSessionsResponse createEmptyInstance() =>
      ListAgentSessionsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListAgentSessionsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListAgentSessionsResponse>(
          ListAgentSessionsResponse.$_createMessage);
  static ListAgentSessionsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<AgentSessionInfo> get sessions => $_getList(0);

  @$pb.TagNumber(2)
  $core.String get nextCursor => $_getSZ(1);
  @$pb.TagNumber(2)
  set nextCursor($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNextCursor() => $_has(1);
  @$pb.TagNumber(2)
  void clearNextCursor() => $_clearField(2);
}

class ListAgentsRequest extends $pb.GeneratedMessage {
  factory ListAgentsRequest() => ListAgentsRequest._();

  ListAgentsRequest._();

  factory ListAgentsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentsRequest()..mergeFromBuffer(data, registry);
  factory ListAgentsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListAgentsRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListAgentsRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentsRequest copyWith(void Function(ListAgentsRequest) updates) =>
      super.copyWith((message) => updates(message as ListAgentsRequest))
          as ListAgentsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListAgentsRequest() / ListAgentsRequest.new instead')
  static ListAgentsRequest create() => ListAgentsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListAgentsRequest._();
  @$core.override
  ListAgentsRequest createEmptyInstance() => ListAgentsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListAgentsRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ListAgentsRequest>(
          ListAgentsRequest.$_createMessage);
  static ListAgentsRequest? _defaultInstance;
}

class ListAgentsResponse extends $pb.GeneratedMessage {
  factory ListAgentsResponse({
    $core.Iterable<Agent>? agents,
  }) {
    final result = ListAgentsResponse._();
    if (agents != null) result.agents.addAll(agents);
    return result;
  }

  ListAgentsResponse._();

  factory ListAgentsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentsResponse()..mergeFromBuffer(data, registry);
  factory ListAgentsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListAgentsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListAgentsResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListAgentsResponse.$_createMessage)
    ..pPM<Agent>(1, _omitFieldNames ? '' : 'agents',
        subBuilder: Agent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListAgentsResponse copyWith(void Function(ListAgentsResponse) updates) =>
      super.copyWith((message) => updates(message as ListAgentsResponse))
          as ListAgentsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ListAgentsResponse() / ListAgentsResponse.new instead')
  static ListAgentsResponse create() => ListAgentsResponse._();
  static $pb.GeneratedMessage $_createMessage() => ListAgentsResponse._();
  @$core.override
  ListAgentsResponse createEmptyInstance() => ListAgentsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListAgentsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListAgentsResponse>(
          ListAgentsResponse.$_createMessage);
  static ListAgentsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Agent> get agents => $_getList(0);
}

class Agent extends $pb.GeneratedMessage {
  factory Agent({
    $core.String? id,
    $core.String? name,
    Availability? availability,
    $core.Iterable<$core.String>? installInstructions,
    $core.String? setupUrl,
  }) {
    final result = Agent._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (availability != null) result.availability = availability;
    if (installInstructions != null)
      result.installInstructions.addAll(installInstructions);
    if (setupUrl != null) result.setupUrl = setupUrl;
    return result;
  }

  Agent._();

  factory Agent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Agent()..mergeFromBuffer(data, registry);
  factory Agent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Agent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Agent',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: Agent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aE<Availability>(3, _omitFieldNames ? '' : 'availability',
        enumValues: Availability.values)
    ..pPS(4, _omitFieldNames ? '' : 'installInstructions')
    ..aOS(5, _omitFieldNames ? '' : 'setupUrl')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Agent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Agent copyWith(void Function(Agent) updates) =>
      super.copyWith((message) => updates(message as Agent)) as Agent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Agent() / Agent.new instead')
  static Agent create() => Agent._();
  static $pb.GeneratedMessage $_createMessage() => Agent._();
  @$core.override
  Agent createEmptyInstance() => Agent._();
  @$core.pragma('dart2js:noInline')
  static Agent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Agent>(Agent.$_createMessage);
  static Agent? _defaultInstance;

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
  Availability get availability => $_getN(2);
  @$pb.TagNumber(3)
  set availability(Availability value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasAvailability() => $_has(2);
  @$pb.TagNumber(3)
  void clearAvailability() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get installInstructions => $_getList(3);

  @$pb.TagNumber(5)
  $core.String get setupUrl => $_getSZ(4);
  @$pb.TagNumber(5)
  set setupUrl($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSetupUrl() => $_has(4);
  @$pb.TagNumber(5)
  void clearSetupUrl() => $_clearField(5);
}

class ListConversationsRequest extends $pb.GeneratedMessage {
  factory ListConversationsRequest() => ListConversationsRequest._();

  ListConversationsRequest._();

  factory ListConversationsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListConversationsRequest()..mergeFromBuffer(data, registry);
  factory ListConversationsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListConversationsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListConversationsRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListConversationsRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListConversationsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListConversationsRequest copyWith(
          void Function(ListConversationsRequest) updates) =>
      super.copyWith((message) => updates(message as ListConversationsRequest))
          as ListConversationsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListConversationsRequest() / ListConversationsRequest.new instead')
  static ListConversationsRequest create() => ListConversationsRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListConversationsRequest._();
  @$core.override
  ListConversationsRequest createEmptyInstance() =>
      ListConversationsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListConversationsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListConversationsRequest>(
          ListConversationsRequest.$_createMessage);
  static ListConversationsRequest? _defaultInstance;
}

class ListConversationsResponse extends $pb.GeneratedMessage {
  factory ListConversationsResponse({
    $core.Iterable<Conversation>? conversations,
  }) {
    final result = ListConversationsResponse._();
    if (conversations != null) result.conversations.addAll(conversations);
    return result;
  }

  ListConversationsResponse._();

  factory ListConversationsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListConversationsResponse()..mergeFromBuffer(data, registry);
  factory ListConversationsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListConversationsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListConversationsResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListConversationsResponse.$_createMessage)
    ..pPM<Conversation>(1, _omitFieldNames ? '' : 'conversations',
        subBuilder: Conversation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListConversationsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListConversationsResponse copyWith(
          void Function(ListConversationsResponse) updates) =>
      super.copyWith((message) => updates(message as ListConversationsResponse))
          as ListConversationsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListConversationsResponse() / ListConversationsResponse.new instead')
  static ListConversationsResponse create() => ListConversationsResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListConversationsResponse._();
  @$core.override
  ListConversationsResponse createEmptyInstance() =>
      ListConversationsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListConversationsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListConversationsResponse>(
          ListConversationsResponse.$_createMessage);
  static ListConversationsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Conversation> get conversations => $_getList(0);
}

enum CreateConversationRequest_Location { absolutePath, home, notSet }

class CreateConversationRequest extends $pb.GeneratedMessage {
  factory CreateConversationRequest({
    $core.String? agentId,
    $core.String? absolutePath,
    HomeDirectory? home,
  }) {
    final result = CreateConversationRequest._();
    if (agentId != null) result.agentId = agentId;
    if (absolutePath != null) result.absolutePath = absolutePath;
    if (home != null) result.home = home;
    return result;
  }

  CreateConversationRequest._();

  factory CreateConversationRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateConversationRequest()..mergeFromBuffer(data, registry);
  factory CreateConversationRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CreateConversationRequest()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, CreateConversationRequest_Location>
      _CreateConversationRequest_LocationByTag = {
    2: CreateConversationRequest_Location.absolutePath,
    3: CreateConversationRequest_Location.home,
    0: CreateConversationRequest_Location.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CreateConversationRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: CreateConversationRequest.$_createMessage)
    ..oo(0, [2, 3])
    ..aOS(1, _omitFieldNames ? '' : 'agentId')
    ..aOS(2, _omitFieldNames ? '' : 'absolutePath')
    ..aOM<HomeDirectory>(3, _omitFieldNames ? '' : 'home',
        subBuilder: HomeDirectory.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateConversationRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CreateConversationRequest copyWith(
          void Function(CreateConversationRequest) updates) =>
      super.copyWith((message) => updates(message as CreateConversationRequest))
          as CreateConversationRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use CreateConversationRequest() / CreateConversationRequest.new instead')
  static CreateConversationRequest create() => CreateConversationRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      CreateConversationRequest._();
  @$core.override
  CreateConversationRequest createEmptyInstance() =>
      CreateConversationRequest._();
  @$core.pragma('dart2js:noInline')
  static CreateConversationRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CreateConversationRequest>(
          CreateConversationRequest.$_createMessage);
  static CreateConversationRequest? _defaultInstance;

  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  CreateConversationRequest_Location whichLocation() =>
      _CreateConversationRequest_LocationByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  void clearLocation() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get agentId => $_getSZ(0);
  @$pb.TagNumber(1)
  set agentId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAgentId() => $_has(0);
  @$pb.TagNumber(1)
  void clearAgentId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get absolutePath => $_getSZ(1);
  @$pb.TagNumber(2)
  set absolutePath($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAbsolutePath() => $_has(1);
  @$pb.TagNumber(2)
  void clearAbsolutePath() => $_clearField(2);

  @$pb.TagNumber(3)
  HomeDirectory get home => $_getN(2);
  @$pb.TagNumber(3)
  set home(HomeDirectory value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasHome() => $_has(2);
  @$pb.TagNumber(3)
  void clearHome() => $_clearField(3);
  @$pb.TagNumber(3)
  HomeDirectory ensureHome() => $_ensure(2);
}

class HomeDirectory extends $pb.GeneratedMessage {
  factory HomeDirectory() => HomeDirectory._();

  HomeDirectory._();

  factory HomeDirectory.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeDirectory()..mergeFromBuffer(data, registry);
  factory HomeDirectory.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeDirectory()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeDirectory',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: HomeDirectory.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeDirectory clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeDirectory copyWith(void Function(HomeDirectory) updates) =>
      super.copyWith((message) => updates(message as HomeDirectory))
          as HomeDirectory;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HomeDirectory() / HomeDirectory.new instead')
  static HomeDirectory create() => HomeDirectory._();
  static $pb.GeneratedMessage $_createMessage() => HomeDirectory._();
  @$core.override
  HomeDirectory createEmptyInstance() => HomeDirectory._();
  @$core.pragma('dart2js:noInline')
  static HomeDirectory getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HomeDirectory>(
          HomeDirectory.$_createMessage);
  static HomeDirectory? _defaultInstance;
}

class ListWorkspaceAgentsRequest extends $pb.GeneratedMessage {
  factory ListWorkspaceAgentsRequest({
    $core.String? workspace,
  }) {
    final result = ListWorkspaceAgentsRequest._();
    if (workspace != null) result.workspace = workspace;
    return result;
  }

  ListWorkspaceAgentsRequest._();

  factory ListWorkspaceAgentsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListWorkspaceAgentsRequest()..mergeFromBuffer(data, registry);
  factory ListWorkspaceAgentsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListWorkspaceAgentsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListWorkspaceAgentsRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListWorkspaceAgentsRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'workspace')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListWorkspaceAgentsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListWorkspaceAgentsRequest copyWith(
          void Function(ListWorkspaceAgentsRequest) updates) =>
      super.copyWith(
              (message) => updates(message as ListWorkspaceAgentsRequest))
          as ListWorkspaceAgentsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListWorkspaceAgentsRequest() / ListWorkspaceAgentsRequest.new instead')
  static ListWorkspaceAgentsRequest create() => ListWorkspaceAgentsRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListWorkspaceAgentsRequest._();
  @$core.override
  ListWorkspaceAgentsRequest createEmptyInstance() =>
      ListWorkspaceAgentsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListWorkspaceAgentsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListWorkspaceAgentsRequest>(
          ListWorkspaceAgentsRequest.$_createMessage);
  static ListWorkspaceAgentsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get workspace => $_getSZ(0);
  @$pb.TagNumber(1)
  set workspace($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasWorkspace() => $_has(0);
  @$pb.TagNumber(1)
  void clearWorkspace() => $_clearField(1);
}

class ListWorkspaceAgentsResponse extends $pb.GeneratedMessage {
  factory ListWorkspaceAgentsResponse({
    $core.Iterable<WorkspaceAgent>? agents,
  }) {
    final result = ListWorkspaceAgentsResponse._();
    if (agents != null) result.agents.addAll(agents);
    return result;
  }

  ListWorkspaceAgentsResponse._();

  factory ListWorkspaceAgentsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListWorkspaceAgentsResponse()..mergeFromBuffer(data, registry);
  factory ListWorkspaceAgentsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListWorkspaceAgentsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListWorkspaceAgentsResponse',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ListWorkspaceAgentsResponse.$_createMessage)
    ..pPM<WorkspaceAgent>(1, _omitFieldNames ? '' : 'agents',
        subBuilder: WorkspaceAgent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListWorkspaceAgentsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListWorkspaceAgentsResponse copyWith(
          void Function(ListWorkspaceAgentsResponse) updates) =>
      super.copyWith(
              (message) => updates(message as ListWorkspaceAgentsResponse))
          as ListWorkspaceAgentsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListWorkspaceAgentsResponse() / ListWorkspaceAgentsResponse.new instead')
  static ListWorkspaceAgentsResponse create() =>
      ListWorkspaceAgentsResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListWorkspaceAgentsResponse._();
  @$core.override
  ListWorkspaceAgentsResponse createEmptyInstance() =>
      ListWorkspaceAgentsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListWorkspaceAgentsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListWorkspaceAgentsResponse>(
          ListWorkspaceAgentsResponse.$_createMessage);
  static ListWorkspaceAgentsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<WorkspaceAgent> get agents => $_getList(0);
}

class SetWorkspaceAgentRequest extends $pb.GeneratedMessage {
  factory SetWorkspaceAgentRequest({
    $core.String? workspace,
    $core.String? id,
    $core.String? agentId,
    $core.String? sessionId,
  }) {
    final result = SetWorkspaceAgentRequest._();
    if (workspace != null) result.workspace = workspace;
    if (id != null) result.id = id;
    if (agentId != null) result.agentId = agentId;
    if (sessionId != null) result.sessionId = sessionId;
    return result;
  }

  SetWorkspaceAgentRequest._();

  factory SetWorkspaceAgentRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetWorkspaceAgentRequest()..mergeFromBuffer(data, registry);
  factory SetWorkspaceAgentRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetWorkspaceAgentRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetWorkspaceAgentRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: SetWorkspaceAgentRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'workspace')
    ..aOS(2, _omitFieldNames ? '' : 'id')
    ..aOS(3, _omitFieldNames ? '' : 'agentId')
    ..aOS(4, _omitFieldNames ? '' : 'sessionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetWorkspaceAgentRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetWorkspaceAgentRequest copyWith(
          void Function(SetWorkspaceAgentRequest) updates) =>
      super.copyWith((message) => updates(message as SetWorkspaceAgentRequest))
          as SetWorkspaceAgentRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetWorkspaceAgentRequest() / SetWorkspaceAgentRequest.new instead')
  static SetWorkspaceAgentRequest create() => SetWorkspaceAgentRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetWorkspaceAgentRequest._();
  @$core.override
  SetWorkspaceAgentRequest createEmptyInstance() =>
      SetWorkspaceAgentRequest._();
  @$core.pragma('dart2js:noInline')
  static SetWorkspaceAgentRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetWorkspaceAgentRequest>(
          SetWorkspaceAgentRequest.$_createMessage);
  static SetWorkspaceAgentRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get workspace => $_getSZ(0);
  @$pb.TagNumber(1)
  set workspace($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasWorkspace() => $_has(0);
  @$pb.TagNumber(1)
  void clearWorkspace() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get id => $_getSZ(1);
  @$pb.TagNumber(2)
  set id($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasId() => $_has(1);
  @$pb.TagNumber(2)
  void clearId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get agentId => $_getSZ(2);
  @$pb.TagNumber(3)
  set agentId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAgentId() => $_has(2);
  @$pb.TagNumber(3)
  void clearAgentId() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get sessionId => $_getSZ(3);
  @$pb.TagNumber(4)
  set sessionId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSessionId() => $_has(3);
  @$pb.TagNumber(4)
  void clearSessionId() => $_clearField(4);
}

class WorkspaceAgentRef extends $pb.GeneratedMessage {
  factory WorkspaceAgentRef({
    $core.String? id,
  }) {
    final result = WorkspaceAgentRef._();
    if (id != null) result.id = id;
    return result;
  }

  WorkspaceAgentRef._();

  factory WorkspaceAgentRef.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkspaceAgentRef()..mergeFromBuffer(data, registry);
  factory WorkspaceAgentRef.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkspaceAgentRef()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WorkspaceAgentRef',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: WorkspaceAgentRef.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkspaceAgentRef clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkspaceAgentRef copyWith(void Function(WorkspaceAgentRef) updates) =>
      super.copyWith((message) => updates(message as WorkspaceAgentRef))
          as WorkspaceAgentRef;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WorkspaceAgentRef() / WorkspaceAgentRef.new instead')
  static WorkspaceAgentRef create() => WorkspaceAgentRef._();
  static $pb.GeneratedMessage $_createMessage() => WorkspaceAgentRef._();
  @$core.override
  WorkspaceAgentRef createEmptyInstance() => WorkspaceAgentRef._();
  @$core.pragma('dart2js:noInline')
  static WorkspaceAgentRef getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WorkspaceAgentRef>(
          WorkspaceAgentRef.$_createMessage);
  static WorkspaceAgentRef? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class WorkspaceAgent extends $pb.GeneratedMessage {
  factory WorkspaceAgent({
    $core.String? id,
    $core.String? agentId,
    $core.String? sessionId,
  }) {
    final result = WorkspaceAgent._();
    if (id != null) result.id = id;
    if (agentId != null) result.agentId = agentId;
    if (sessionId != null) result.sessionId = sessionId;
    return result;
  }

  WorkspaceAgent._();

  factory WorkspaceAgent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkspaceAgent()..mergeFromBuffer(data, registry);
  factory WorkspaceAgent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WorkspaceAgent()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WorkspaceAgent',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: WorkspaceAgent.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'agentId')
    ..aOS(3, _omitFieldNames ? '' : 'sessionId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkspaceAgent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WorkspaceAgent copyWith(void Function(WorkspaceAgent) updates) =>
      super.copyWith((message) => updates(message as WorkspaceAgent))
          as WorkspaceAgent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WorkspaceAgent() / WorkspaceAgent.new instead')
  static WorkspaceAgent create() => WorkspaceAgent._();
  static $pb.GeneratedMessage $_createMessage() => WorkspaceAgent._();
  @$core.override
  WorkspaceAgent createEmptyInstance() => WorkspaceAgent._();
  @$core.pragma('dart2js:noInline')
  static WorkspaceAgent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WorkspaceAgent>(
          WorkspaceAgent.$_createMessage);
  static WorkspaceAgent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get agentId => $_getSZ(1);
  @$pb.TagNumber(2)
  set agentId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAgentId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAgentId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get sessionId => $_getSZ(2);
  @$pb.TagNumber(3)
  set sessionId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSessionId() => $_has(2);
  @$pb.TagNumber(3)
  void clearSessionId() => $_clearField(3);
}

class ConversationRef extends $pb.GeneratedMessage {
  factory ConversationRef({
    $core.String? conversationId,
  }) {
    final result = ConversationRef._();
    if (conversationId != null) result.conversationId = conversationId;
    return result;
  }

  ConversationRef._();

  factory ConversationRef.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationRef()..mergeFromBuffer(data, registry);
  factory ConversationRef.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationRef()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConversationRef',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ConversationRef.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'conversationId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationRef clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationRef copyWith(void Function(ConversationRef) updates) =>
      super.copyWith((message) => updates(message as ConversationRef))
          as ConversationRef;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConversationRef() / ConversationRef.new instead')
  static ConversationRef create() => ConversationRef._();
  static $pb.GeneratedMessage $_createMessage() => ConversationRef._();
  @$core.override
  ConversationRef createEmptyInstance() => ConversationRef._();
  @$core.pragma('dart2js:noInline')
  static ConversationRef getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConversationRef>(
          ConversationRef.$_createMessage);
  static ConversationRef? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get conversationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set conversationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConversationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversationId() => $_clearField(1);
}

class Conversation extends $pb.GeneratedMessage {
  factory Conversation({
    $core.String? id,
    $core.String? agentId,
    $core.String? workingDirectory,
    ConversationState? state,
    $core.bool? steering,
    $core.int? queuedPrompts,
    $core.String? error,
    $core.String? agentSessionId,
    $core.int? attachedViews,
  }) {
    final result = Conversation._();
    if (id != null) result.id = id;
    if (agentId != null) result.agentId = agentId;
    if (workingDirectory != null) result.workingDirectory = workingDirectory;
    if (state != null) result.state = state;
    if (steering != null) result.steering = steering;
    if (queuedPrompts != null) result.queuedPrompts = queuedPrompts;
    if (error != null) result.error = error;
    if (agentSessionId != null) result.agentSessionId = agentSessionId;
    if (attachedViews != null) result.attachedViews = attachedViews;
    return result;
  }

  Conversation._();

  factory Conversation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Conversation()..mergeFromBuffer(data, registry);
  factory Conversation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Conversation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Conversation',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: Conversation.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'agentId')
    ..aOS(3, _omitFieldNames ? '' : 'workingDirectory')
    ..aE<ConversationState>(4, _omitFieldNames ? '' : 'state',
        enumValues: ConversationState.values)
    ..aOB(5, _omitFieldNames ? '' : 'steering')
    ..aI(6, _omitFieldNames ? '' : 'queuedPrompts',
        fieldType: $pb.PbFieldType.OU3)
    ..aOS(7, _omitFieldNames ? '' : 'error')
    ..aOS(9, _omitFieldNames ? '' : 'agentSessionId')
    ..aI(10, _omitFieldNames ? '' : 'attachedViews',
        fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Conversation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Conversation copyWith(void Function(Conversation) updates) =>
      super.copyWith((message) => updates(message as Conversation))
          as Conversation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Conversation() / Conversation.new instead')
  static Conversation create() => Conversation._();
  static $pb.GeneratedMessage $_createMessage() => Conversation._();
  @$core.override
  Conversation createEmptyInstance() => Conversation._();
  @$core.pragma('dart2js:noInline')
  static Conversation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Conversation>(
          Conversation.$_createMessage);
  static Conversation? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get agentId => $_getSZ(1);
  @$pb.TagNumber(2)
  set agentId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAgentId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAgentId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get workingDirectory => $_getSZ(2);
  @$pb.TagNumber(3)
  set workingDirectory($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasWorkingDirectory() => $_has(2);
  @$pb.TagNumber(3)
  void clearWorkingDirectory() => $_clearField(3);

  @$pb.TagNumber(4)
  ConversationState get state => $_getN(3);
  @$pb.TagNumber(4)
  set state(ConversationState value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasState() => $_has(3);
  @$pb.TagNumber(4)
  void clearState() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get steering => $_getBF(4);
  @$pb.TagNumber(5)
  set steering($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSteering() => $_has(4);
  @$pb.TagNumber(5)
  void clearSteering() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get queuedPrompts => $_getIZ(5);
  @$pb.TagNumber(6)
  set queuedPrompts($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasQueuedPrompts() => $_has(5);
  @$pb.TagNumber(6)
  void clearQueuedPrompts() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get error => $_getSZ(6);
  @$pb.TagNumber(7)
  set error($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasError() => $_has(6);
  @$pb.TagNumber(7)
  void clearError() => $_clearField(7);

  @$pb.TagNumber(9)
  $core.String get agentSessionId => $_getSZ(7);
  @$pb.TagNumber(9)
  set agentSessionId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(9)
  $core.bool hasAgentSessionId() => $_has(7);
  @$pb.TagNumber(9)
  void clearAgentSessionId() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.int get attachedViews => $_getIZ(8);
  @$pb.TagNumber(10)
  set attachedViews($core.int value) => $_setUnsignedInt32(8, value);
  @$pb.TagNumber(10)
  $core.bool hasAttachedViews() => $_has(8);
  @$pb.TagNumber(10)
  void clearAttachedViews() => $_clearField(10);
}

/// ACP JSON fields preserve agent-specific metadata and option types.
class SessionMetadata extends $pb.GeneratedMessage {
  factory SessionMetadata({
    $core.String? initializeResultJson,
    $core.String? newSessionResultJson,
    $core.String? configOptionsJson,
    $core.String? usageJson,
    $core.String? availableCommandsJson,
    $core.String? lastPromptResultJson,
    PromptCapabilities? promptCapabilities,
    $core.String? sessionModesJson,
  }) {
    final result = SessionMetadata._();
    if (initializeResultJson != null)
      result.initializeResultJson = initializeResultJson;
    if (newSessionResultJson != null)
      result.newSessionResultJson = newSessionResultJson;
    if (configOptionsJson != null) result.configOptionsJson = configOptionsJson;
    if (usageJson != null) result.usageJson = usageJson;
    if (availableCommandsJson != null)
      result.availableCommandsJson = availableCommandsJson;
    if (lastPromptResultJson != null)
      result.lastPromptResultJson = lastPromptResultJson;
    if (promptCapabilities != null)
      result.promptCapabilities = promptCapabilities;
    if (sessionModesJson != null) result.sessionModesJson = sessionModesJson;
    return result;
  }

  SessionMetadata._();

  factory SessionMetadata.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionMetadata()..mergeFromBuffer(data, registry);
  factory SessionMetadata.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SessionMetadata()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SessionMetadata',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: SessionMetadata.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'initializeResultJson')
    ..aOS(2, _omitFieldNames ? '' : 'newSessionResultJson')
    ..aOS(3, _omitFieldNames ? '' : 'configOptionsJson')
    ..aOS(4, _omitFieldNames ? '' : 'usageJson')
    ..aOS(5, _omitFieldNames ? '' : 'availableCommandsJson')
    ..aOS(6, _omitFieldNames ? '' : 'lastPromptResultJson')
    ..aOM<PromptCapabilities>(7, _omitFieldNames ? '' : 'promptCapabilities',
        subBuilder: PromptCapabilities.$_createMessage)
    ..aOS(8, _omitFieldNames ? '' : 'sessionModesJson')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionMetadata clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SessionMetadata copyWith(void Function(SessionMetadata) updates) =>
      super.copyWith((message) => updates(message as SessionMetadata))
          as SessionMetadata;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SessionMetadata() / SessionMetadata.new instead')
  static SessionMetadata create() => SessionMetadata._();
  static $pb.GeneratedMessage $_createMessage() => SessionMetadata._();
  @$core.override
  SessionMetadata createEmptyInstance() => SessionMetadata._();
  @$core.pragma('dart2js:noInline')
  static SessionMetadata getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SessionMetadata>(
          SessionMetadata.$_createMessage);
  static SessionMetadata? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get initializeResultJson => $_getSZ(0);
  @$pb.TagNumber(1)
  set initializeResultJson($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInitializeResultJson() => $_has(0);
  @$pb.TagNumber(1)
  void clearInitializeResultJson() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get newSessionResultJson => $_getSZ(1);
  @$pb.TagNumber(2)
  set newSessionResultJson($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNewSessionResultJson() => $_has(1);
  @$pb.TagNumber(2)
  void clearNewSessionResultJson() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get configOptionsJson => $_getSZ(2);
  @$pb.TagNumber(3)
  set configOptionsJson($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasConfigOptionsJson() => $_has(2);
  @$pb.TagNumber(3)
  void clearConfigOptionsJson() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get usageJson => $_getSZ(3);
  @$pb.TagNumber(4)
  set usageJson($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUsageJson() => $_has(3);
  @$pb.TagNumber(4)
  void clearUsageJson() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get availableCommandsJson => $_getSZ(4);
  @$pb.TagNumber(5)
  set availableCommandsJson($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAvailableCommandsJson() => $_has(4);
  @$pb.TagNumber(5)
  void clearAvailableCommandsJson() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get lastPromptResultJson => $_getSZ(5);
  @$pb.TagNumber(6)
  set lastPromptResultJson($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLastPromptResultJson() => $_has(5);
  @$pb.TagNumber(6)
  void clearLastPromptResultJson() => $_clearField(6);

  @$pb.TagNumber(7)
  PromptCapabilities get promptCapabilities => $_getN(6);
  @$pb.TagNumber(7)
  set promptCapabilities(PromptCapabilities value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasPromptCapabilities() => $_has(6);
  @$pb.TagNumber(7)
  void clearPromptCapabilities() => $_clearField(7);
  @$pb.TagNumber(7)
  PromptCapabilities ensurePromptCapabilities() => $_ensure(6);

  @$pb.TagNumber(8)
  $core.String get sessionModesJson => $_getSZ(7);
  @$pb.TagNumber(8)
  set sessionModesJson($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasSessionModesJson() => $_has(7);
  @$pb.TagNumber(8)
  void clearSessionModesJson() => $_clearField(8);
}

class SetSessionModeRequest extends $pb.GeneratedMessage {
  factory SetSessionModeRequest({
    $core.String? conversationId,
    $core.String? modeId,
  }) {
    final result = SetSessionModeRequest._();
    if (conversationId != null) result.conversationId = conversationId;
    if (modeId != null) result.modeId = modeId;
    return result;
  }

  SetSessionModeRequest._();

  factory SetSessionModeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSessionModeRequest()..mergeFromBuffer(data, registry);
  factory SetSessionModeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSessionModeRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetSessionModeRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: SetSessionModeRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'conversationId')
    ..aOS(2, _omitFieldNames ? '' : 'modeId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSessionModeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSessionModeRequest copyWith(
          void Function(SetSessionModeRequest) updates) =>
      super.copyWith((message) => updates(message as SetSessionModeRequest))
          as SetSessionModeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetSessionModeRequest() / SetSessionModeRequest.new instead')
  static SetSessionModeRequest create() => SetSessionModeRequest._();
  static $pb.GeneratedMessage $_createMessage() => SetSessionModeRequest._();
  @$core.override
  SetSessionModeRequest createEmptyInstance() => SetSessionModeRequest._();
  @$core.pragma('dart2js:noInline')
  static SetSessionModeRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetSessionModeRequest>(
          SetSessionModeRequest.$_createMessage);
  static SetSessionModeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get conversationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set conversationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConversationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get modeId => $_getSZ(1);
  @$pb.TagNumber(2)
  set modeId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasModeId() => $_has(1);
  @$pb.TagNumber(2)
  void clearModeId() => $_clearField(2);
}

enum SetSessionConfigOptionRequest_Value { selectValue, booleanValue, notSet }

class SetSessionConfigOptionRequest extends $pb.GeneratedMessage {
  factory SetSessionConfigOptionRequest({
    $core.String? conversationId,
    $core.String? configId,
    $core.String? selectValue,
    $core.bool? booleanValue,
  }) {
    final result = SetSessionConfigOptionRequest._();
    if (conversationId != null) result.conversationId = conversationId;
    if (configId != null) result.configId = configId;
    if (selectValue != null) result.selectValue = selectValue;
    if (booleanValue != null) result.booleanValue = booleanValue;
    return result;
  }

  SetSessionConfigOptionRequest._();

  factory SetSessionConfigOptionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSessionConfigOptionRequest()..mergeFromBuffer(data, registry);
  factory SetSessionConfigOptionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SetSessionConfigOptionRequest()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, SetSessionConfigOptionRequest_Value>
      _SetSessionConfigOptionRequest_ValueByTag = {
    3: SetSessionConfigOptionRequest_Value.selectValue,
    4: SetSessionConfigOptionRequest_Value.booleanValue,
    0: SetSessionConfigOptionRequest_Value.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetSessionConfigOptionRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: SetSessionConfigOptionRequest.$_createMessage)
    ..oo(0, [3, 4])
    ..aOS(1, _omitFieldNames ? '' : 'conversationId')
    ..aOS(2, _omitFieldNames ? '' : 'configId')
    ..aOS(3, _omitFieldNames ? '' : 'selectValue')
    ..aOB(4, _omitFieldNames ? '' : 'booleanValue')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSessionConfigOptionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSessionConfigOptionRequest copyWith(
          void Function(SetSessionConfigOptionRequest) updates) =>
      super.copyWith(
              (message) => updates(message as SetSessionConfigOptionRequest))
          as SetSessionConfigOptionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use SetSessionConfigOptionRequest() / SetSessionConfigOptionRequest.new instead')
  static SetSessionConfigOptionRequest create() =>
      SetSessionConfigOptionRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      SetSessionConfigOptionRequest._();
  @$core.override
  SetSessionConfigOptionRequest createEmptyInstance() =>
      SetSessionConfigOptionRequest._();
  @$core.pragma('dart2js:noInline')
  static SetSessionConfigOptionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetSessionConfigOptionRequest>(
          SetSessionConfigOptionRequest.$_createMessage);
  static SetSessionConfigOptionRequest? _defaultInstance;

  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  SetSessionConfigOptionRequest_Value whichValue() =>
      _SetSessionConfigOptionRequest_ValueByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  void clearValue() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get conversationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set conversationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConversationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get configId => $_getSZ(1);
  @$pb.TagNumber(2)
  set configId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConfigId() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get selectValue => $_getSZ(2);
  @$pb.TagNumber(3)
  set selectValue($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSelectValue() => $_has(2);
  @$pb.TagNumber(3)
  void clearSelectValue() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get booleanValue => $_getBF(3);
  @$pb.TagNumber(4)
  set booleanValue($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBooleanValue() => $_has(3);
  @$pb.TagNumber(4)
  void clearBooleanValue() => $_clearField(4);
}

class SendPromptRequest extends $pb.GeneratedMessage {
  factory SendPromptRequest({
    $core.String? conversationId,
    $core.String? text,
    $core.bool? steer,
    $core.Iterable<PromptContent>? content,
  }) {
    final result = SendPromptRequest._();
    if (conversationId != null) result.conversationId = conversationId;
    if (text != null) result.text = text;
    if (steer != null) result.steer = steer;
    if (content != null) result.content.addAll(content);
    return result;
  }

  SendPromptRequest._();

  factory SendPromptRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SendPromptRequest()..mergeFromBuffer(data, registry);
  factory SendPromptRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SendPromptRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SendPromptRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: SendPromptRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'conversationId')
    ..aOS(2, _omitFieldNames ? '' : 'text')
    ..aOB(3, _omitFieldNames ? '' : 'steer')
    ..pPM<PromptContent>(4, _omitFieldNames ? '' : 'content',
        subBuilder: PromptContent.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SendPromptRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SendPromptRequest copyWith(void Function(SendPromptRequest) updates) =>
      super.copyWith((message) => updates(message as SendPromptRequest))
          as SendPromptRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SendPromptRequest() / SendPromptRequest.new instead')
  static SendPromptRequest create() => SendPromptRequest._();
  static $pb.GeneratedMessage $_createMessage() => SendPromptRequest._();
  @$core.override
  SendPromptRequest createEmptyInstance() => SendPromptRequest._();
  @$core.pragma('dart2js:noInline')
  static SendPromptRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SendPromptRequest>(
          SendPromptRequest.$_createMessage);
  static SendPromptRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get conversationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set conversationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConversationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get text => $_getSZ(1);
  @$pb.TagNumber(2)
  set text($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasText() => $_has(1);
  @$pb.TagNumber(2)
  void clearText() => $_clearField(2);

  /// Prefer the advertised steering extension for a running turn.
  @$pb.TagNumber(3)
  $core.bool get steer => $_getBF(2);
  @$pb.TagNumber(3)
  set steer($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSteer() => $_has(2);
  @$pb.TagNumber(3)
  void clearSteer() => $_clearField(3);

  /// Appended after legacy text, in the order supplied.
  @$pb.TagNumber(4)
  $pb.PbList<PromptContent> get content => $_getList(3);
}

class PromptCapabilities extends $pb.GeneratedMessage {
  factory PromptCapabilities({
    $core.bool? image,
    $core.bool? audio,
    $core.bool? embeddedContext,
  }) {
    final result = PromptCapabilities._();
    if (image != null) result.image = image;
    if (audio != null) result.audio = audio;
    if (embeddedContext != null) result.embeddedContext = embeddedContext;
    return result;
  }

  PromptCapabilities._();

  factory PromptCapabilities.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptCapabilities()..mergeFromBuffer(data, registry);
  factory PromptCapabilities.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptCapabilities()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PromptCapabilities',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: PromptCapabilities.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'image')
    ..aOB(2, _omitFieldNames ? '' : 'audio')
    ..aOB(3, _omitFieldNames ? '' : 'embeddedContext')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptCapabilities clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptCapabilities copyWith(void Function(PromptCapabilities) updates) =>
      super.copyWith((message) => updates(message as PromptCapabilities))
          as PromptCapabilities;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PromptCapabilities() / PromptCapabilities.new instead')
  static PromptCapabilities create() => PromptCapabilities._();
  static $pb.GeneratedMessage $_createMessage() => PromptCapabilities._();
  @$core.override
  PromptCapabilities createEmptyInstance() => PromptCapabilities._();
  @$core.pragma('dart2js:noInline')
  static PromptCapabilities getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PromptCapabilities>(
          PromptCapabilities.$_createMessage);
  static PromptCapabilities? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get image => $_getBF(0);
  @$pb.TagNumber(1)
  set image($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasImage() => $_has(0);
  @$pb.TagNumber(1)
  void clearImage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get audio => $_getBF(1);
  @$pb.TagNumber(2)
  set audio($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAudio() => $_has(1);
  @$pb.TagNumber(2)
  void clearAudio() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get embeddedContext => $_getBF(2);
  @$pb.TagNumber(3)
  set embeddedContext($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEmbeddedContext() => $_has(2);
  @$pb.TagNumber(3)
  void clearEmbeddedContext() => $_clearField(3);
}

enum PromptContent_Block { text, image, audio, resourceLink, resource, notSet }

class PromptContent extends $pb.GeneratedMessage {
  factory PromptContent({
    $core.String? text,
    PromptMedia? image,
    PromptMedia? audio,
    PromptResourceLink? resourceLink,
    PromptEmbeddedResource? resource,
  }) {
    final result = PromptContent._();
    if (text != null) result.text = text;
    if (image != null) result.image = image;
    if (audio != null) result.audio = audio;
    if (resourceLink != null) result.resourceLink = resourceLink;
    if (resource != null) result.resource = resource;
    return result;
  }

  PromptContent._();

  factory PromptContent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptContent()..mergeFromBuffer(data, registry);
  factory PromptContent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptContent()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, PromptContent_Block>
      _PromptContent_BlockByTag = {
    1: PromptContent_Block.text,
    2: PromptContent_Block.image,
    3: PromptContent_Block.audio,
    4: PromptContent_Block.resourceLink,
    5: PromptContent_Block.resource,
    0: PromptContent_Block.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PromptContent',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: PromptContent.$_createMessage)
    ..oo(0, [1, 2, 3, 4, 5])
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..aOM<PromptMedia>(2, _omitFieldNames ? '' : 'image',
        subBuilder: PromptMedia.$_createMessage)
    ..aOM<PromptMedia>(3, _omitFieldNames ? '' : 'audio',
        subBuilder: PromptMedia.$_createMessage)
    ..aOM<PromptResourceLink>(4, _omitFieldNames ? '' : 'resourceLink',
        subBuilder: PromptResourceLink.$_createMessage)
    ..aOM<PromptEmbeddedResource>(5, _omitFieldNames ? '' : 'resource',
        subBuilder: PromptEmbeddedResource.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptContent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptContent copyWith(void Function(PromptContent) updates) =>
      super.copyWith((message) => updates(message as PromptContent))
          as PromptContent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PromptContent() / PromptContent.new instead')
  static PromptContent create() => PromptContent._();
  static $pb.GeneratedMessage $_createMessage() => PromptContent._();
  @$core.override
  PromptContent createEmptyInstance() => PromptContent._();
  @$core.pragma('dart2js:noInline')
  static PromptContent getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PromptContent>(
          PromptContent.$_createMessage);
  static PromptContent? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  PromptContent_Block whichBlock() =>
      _PromptContent_BlockByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  void clearBlock() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  @$pb.TagNumber(2)
  PromptMedia get image => $_getN(1);
  @$pb.TagNumber(2)
  set image(PromptMedia value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasImage() => $_has(1);
  @$pb.TagNumber(2)
  void clearImage() => $_clearField(2);
  @$pb.TagNumber(2)
  PromptMedia ensureImage() => $_ensure(1);

  @$pb.TagNumber(3)
  PromptMedia get audio => $_getN(2);
  @$pb.TagNumber(3)
  set audio(PromptMedia value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasAudio() => $_has(2);
  @$pb.TagNumber(3)
  void clearAudio() => $_clearField(3);
  @$pb.TagNumber(3)
  PromptMedia ensureAudio() => $_ensure(2);

  @$pb.TagNumber(4)
  PromptResourceLink get resourceLink => $_getN(3);
  @$pb.TagNumber(4)
  set resourceLink(PromptResourceLink value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasResourceLink() => $_has(3);
  @$pb.TagNumber(4)
  void clearResourceLink() => $_clearField(4);
  @$pb.TagNumber(4)
  PromptResourceLink ensureResourceLink() => $_ensure(3);

  @$pb.TagNumber(5)
  PromptEmbeddedResource get resource => $_getN(4);
  @$pb.TagNumber(5)
  set resource(PromptEmbeddedResource value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasResource() => $_has(4);
  @$pb.TagNumber(5)
  void clearResource() => $_clearField(5);
  @$pb.TagNumber(5)
  PromptEmbeddedResource ensureResource() => $_ensure(4);
}

class PromptMedia extends $pb.GeneratedMessage {
  factory PromptMedia({
    $core.List<$core.int>? data,
    $core.String? mimeType,
    $core.String? name,
  }) {
    final result = PromptMedia._();
    if (data != null) result.data = data;
    if (mimeType != null) result.mimeType = mimeType;
    if (name != null) result.name = name;
    return result;
  }

  PromptMedia._();

  factory PromptMedia.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptMedia()..mergeFromBuffer(data, registry);
  factory PromptMedia.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptMedia()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PromptMedia',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: PromptMedia.$_createMessage)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'mimeType')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptMedia clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptMedia copyWith(void Function(PromptMedia) updates) =>
      super.copyWith((message) => updates(message as PromptMedia))
          as PromptMedia;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PromptMedia() / PromptMedia.new instead')
  static PromptMedia create() => PromptMedia._();
  static $pb.GeneratedMessage $_createMessage() => PromptMedia._();
  @$core.override
  PromptMedia createEmptyInstance() => PromptMedia._();
  @$core.pragma('dart2js:noInline')
  static PromptMedia getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PromptMedia>(
          PromptMedia.$_createMessage);
  static PromptMedia? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get data => $_getN(0);
  @$pb.TagNumber(1)
  set data($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasData() => $_has(0);
  @$pb.TagNumber(1)
  void clearData() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get mimeType => $_getSZ(1);
  @$pb.TagNumber(2)
  set mimeType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMimeType() => $_has(1);
  @$pb.TagNumber(2)
  void clearMimeType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);
}

class PromptResourceLink extends $pb.GeneratedMessage {
  factory PromptResourceLink({
    $core.String? uri,
    $core.String? name,
    $core.String? mimeType,
    $fixnum.Int64? size,
    $core.String? description,
  }) {
    final result = PromptResourceLink._();
    if (uri != null) result.uri = uri;
    if (name != null) result.name = name;
    if (mimeType != null) result.mimeType = mimeType;
    if (size != null) result.size = size;
    if (description != null) result.description = description;
    return result;
  }

  PromptResourceLink._();

  factory PromptResourceLink.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptResourceLink()..mergeFromBuffer(data, registry);
  factory PromptResourceLink.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptResourceLink()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PromptResourceLink',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: PromptResourceLink.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'uri')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'mimeType')
    ..aInt64(4, _omitFieldNames ? '' : 'size')
    ..aOS(5, _omitFieldNames ? '' : 'description')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptResourceLink clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptResourceLink copyWith(void Function(PromptResourceLink) updates) =>
      super.copyWith((message) => updates(message as PromptResourceLink))
          as PromptResourceLink;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PromptResourceLink() / PromptResourceLink.new instead')
  static PromptResourceLink create() => PromptResourceLink._();
  static $pb.GeneratedMessage $_createMessage() => PromptResourceLink._();
  @$core.override
  PromptResourceLink createEmptyInstance() => PromptResourceLink._();
  @$core.pragma('dart2js:noInline')
  static PromptResourceLink getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PromptResourceLink>(
          PromptResourceLink.$_createMessage);
  static PromptResourceLink? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get uri => $_getSZ(0);
  @$pb.TagNumber(1)
  set uri($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUri() => $_has(0);
  @$pb.TagNumber(1)
  void clearUri() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get mimeType => $_getSZ(2);
  @$pb.TagNumber(3)
  set mimeType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMimeType() => $_has(2);
  @$pb.TagNumber(3)
  void clearMimeType() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get size => $_getI64(3);
  @$pb.TagNumber(4)
  set size($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get description => $_getSZ(4);
  @$pb.TagNumber(5)
  set description($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDescription() => $_has(4);
  @$pb.TagNumber(5)
  void clearDescription() => $_clearField(5);
}

enum PromptEmbeddedResource_Data { text, blob, notSet }

class PromptEmbeddedResource extends $pb.GeneratedMessage {
  factory PromptEmbeddedResource({
    $core.String? uri,
    $core.String? mimeType,
    $core.String? text,
    $core.List<$core.int>? blob,
  }) {
    final result = PromptEmbeddedResource._();
    if (uri != null) result.uri = uri;
    if (mimeType != null) result.mimeType = mimeType;
    if (text != null) result.text = text;
    if (blob != null) result.blob = blob;
    return result;
  }

  PromptEmbeddedResource._();

  factory PromptEmbeddedResource.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptEmbeddedResource()..mergeFromBuffer(data, registry);
  factory PromptEmbeddedResource.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PromptEmbeddedResource()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, PromptEmbeddedResource_Data>
      _PromptEmbeddedResource_DataByTag = {
    3: PromptEmbeddedResource_Data.text,
    4: PromptEmbeddedResource_Data.blob,
    0: PromptEmbeddedResource_Data.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PromptEmbeddedResource',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: PromptEmbeddedResource.$_createMessage)
    ..oo(0, [3, 4])
    ..aOS(1, _omitFieldNames ? '' : 'uri')
    ..aOS(2, _omitFieldNames ? '' : 'mimeType')
    ..aOS(3, _omitFieldNames ? '' : 'text')
    ..a<$core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'blob', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptEmbeddedResource clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PromptEmbeddedResource copyWith(
          void Function(PromptEmbeddedResource) updates) =>
      super.copyWith((message) => updates(message as PromptEmbeddedResource))
          as PromptEmbeddedResource;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use PromptEmbeddedResource() / PromptEmbeddedResource.new instead')
  static PromptEmbeddedResource create() => PromptEmbeddedResource._();
  static $pb.GeneratedMessage $_createMessage() => PromptEmbeddedResource._();
  @$core.override
  PromptEmbeddedResource createEmptyInstance() => PromptEmbeddedResource._();
  @$core.pragma('dart2js:noInline')
  static PromptEmbeddedResource getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PromptEmbeddedResource>(
          PromptEmbeddedResource.$_createMessage);
  static PromptEmbeddedResource? _defaultInstance;

  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  PromptEmbeddedResource_Data whichData() =>
      _PromptEmbeddedResource_DataByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  void clearData() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get uri => $_getSZ(0);
  @$pb.TagNumber(1)
  set uri($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUri() => $_has(0);
  @$pb.TagNumber(1)
  void clearUri() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get mimeType => $_getSZ(1);
  @$pb.TagNumber(2)
  set mimeType($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMimeType() => $_has(1);
  @$pb.TagNumber(2)
  void clearMimeType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get text => $_getSZ(2);
  @$pb.TagNumber(3)
  set text($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasText() => $_has(2);
  @$pb.TagNumber(3)
  void clearText() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.int> get blob => $_getN(3);
  @$pb.TagNumber(4)
  set blob($core.List<$core.int> value) => $_setBytes(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBlob() => $_has(3);
  @$pb.TagNumber(4)
  void clearBlob() => $_clearField(4);
}

class Elicitation extends $pb.GeneratedMessage {
  factory Elicitation({
    $core.String? id,
    $core.String? message,
    $core.String? schemaJson,
  }) {
    final result = Elicitation._();
    if (id != null) result.id = id;
    if (message != null) result.message = message;
    if (schemaJson != null) result.schemaJson = schemaJson;
    return result;
  }

  Elicitation._();

  factory Elicitation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Elicitation()..mergeFromBuffer(data, registry);
  factory Elicitation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Elicitation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Elicitation',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: Elicitation.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'message')
    ..aOS(3, _omitFieldNames ? '' : 'schemaJson')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Elicitation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Elicitation copyWith(void Function(Elicitation) updates) =>
      super.copyWith((message) => updates(message as Elicitation))
          as Elicitation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Elicitation() / Elicitation.new instead')
  static Elicitation create() => Elicitation._();
  static $pb.GeneratedMessage $_createMessage() => Elicitation._();
  @$core.override
  Elicitation createEmptyInstance() => Elicitation._();
  @$core.pragma('dart2js:noInline')
  static Elicitation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Elicitation>(
          Elicitation.$_createMessage);
  static Elicitation? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get message => $_getSZ(1);
  @$pb.TagNumber(2)
  set message($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get schemaJson => $_getSZ(2);
  @$pb.TagNumber(3)
  set schemaJson($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSchemaJson() => $_has(2);
  @$pb.TagNumber(3)
  void clearSchemaJson() => $_clearField(3);
}

enum AnswerElicitationRequest_Answer { contentJson, decline, notSet }

class AnswerElicitationRequest extends $pb.GeneratedMessage {
  factory AnswerElicitationRequest({
    $core.String? conversationId,
    $core.String? elicitationId,
    $core.String? contentJson,
    DeclineElicitation? decline,
  }) {
    final result = AnswerElicitationRequest._();
    if (conversationId != null) result.conversationId = conversationId;
    if (elicitationId != null) result.elicitationId = elicitationId;
    if (contentJson != null) result.contentJson = contentJson;
    if (decline != null) result.decline = decline;
    return result;
  }

  AnswerElicitationRequest._();

  factory AnswerElicitationRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswerElicitationRequest()..mergeFromBuffer(data, registry);
  factory AnswerElicitationRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswerElicitationRequest()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, AnswerElicitationRequest_Answer>
      _AnswerElicitationRequest_AnswerByTag = {
    3: AnswerElicitationRequest_Answer.contentJson,
    4: AnswerElicitationRequest_Answer.decline,
    0: AnswerElicitationRequest_Answer.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AnswerElicitationRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: AnswerElicitationRequest.$_createMessage)
    ..oo(0, [3, 4])
    ..aOS(1, _omitFieldNames ? '' : 'conversationId')
    ..aOS(2, _omitFieldNames ? '' : 'elicitationId')
    ..aOS(3, _omitFieldNames ? '' : 'contentJson')
    ..aOM<DeclineElicitation>(4, _omitFieldNames ? '' : 'decline',
        subBuilder: DeclineElicitation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswerElicitationRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswerElicitationRequest copyWith(
          void Function(AnswerElicitationRequest) updates) =>
      super.copyWith((message) => updates(message as AnswerElicitationRequest))
          as AnswerElicitationRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AnswerElicitationRequest() / AnswerElicitationRequest.new instead')
  static AnswerElicitationRequest create() => AnswerElicitationRequest._();
  static $pb.GeneratedMessage $_createMessage() => AnswerElicitationRequest._();
  @$core.override
  AnswerElicitationRequest createEmptyInstance() =>
      AnswerElicitationRequest._();
  @$core.pragma('dart2js:noInline')
  static AnswerElicitationRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AnswerElicitationRequest>(
          AnswerElicitationRequest.$_createMessage);
  static AnswerElicitationRequest? _defaultInstance;

  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  AnswerElicitationRequest_Answer whichAnswer() =>
      _AnswerElicitationRequest_AnswerByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  void clearAnswer() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get conversationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set conversationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConversationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get elicitationId => $_getSZ(1);
  @$pb.TagNumber(2)
  set elicitationId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasElicitationId() => $_has(1);
  @$pb.TagNumber(2)
  void clearElicitationId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get contentJson => $_getSZ(2);
  @$pb.TagNumber(3)
  set contentJson($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasContentJson() => $_has(2);
  @$pb.TagNumber(3)
  void clearContentJson() => $_clearField(3);

  @$pb.TagNumber(4)
  DeclineElicitation get decline => $_getN(3);
  @$pb.TagNumber(4)
  set decline(DeclineElicitation value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasDecline() => $_has(3);
  @$pb.TagNumber(4)
  void clearDecline() => $_clearField(4);
  @$pb.TagNumber(4)
  DeclineElicitation ensureDecline() => $_ensure(3);
}

class DeclineElicitation extends $pb.GeneratedMessage {
  factory DeclineElicitation() => DeclineElicitation._();

  DeclineElicitation._();

  factory DeclineElicitation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeclineElicitation()..mergeFromBuffer(data, registry);
  factory DeclineElicitation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      DeclineElicitation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeclineElicitation',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: DeclineElicitation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeclineElicitation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeclineElicitation copyWith(void Function(DeclineElicitation) updates) =>
      super.copyWith((message) => updates(message as DeclineElicitation))
          as DeclineElicitation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use DeclineElicitation() / DeclineElicitation.new instead')
  static DeclineElicitation create() => DeclineElicitation._();
  static $pb.GeneratedMessage $_createMessage() => DeclineElicitation._();
  @$core.override
  DeclineElicitation createEmptyInstance() => DeclineElicitation._();
  @$core.pragma('dart2js:noInline')
  static DeclineElicitation getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeclineElicitation>(
          DeclineElicitation.$_createMessage);
  static DeclineElicitation? _defaultInstance;
}

enum AnswerPermissionRequest_Answer { optionId, cancel, notSet }

class AnswerPermissionRequest extends $pb.GeneratedMessage {
  factory AnswerPermissionRequest({
    $core.String? conversationId,
    $core.String? permissionId,
    $core.String? optionId,
    CancelPermission? cancel,
  }) {
    final result = AnswerPermissionRequest._();
    if (conversationId != null) result.conversationId = conversationId;
    if (permissionId != null) result.permissionId = permissionId;
    if (optionId != null) result.optionId = optionId;
    if (cancel != null) result.cancel = cancel;
    return result;
  }

  AnswerPermissionRequest._();

  factory AnswerPermissionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswerPermissionRequest()..mergeFromBuffer(data, registry);
  factory AnswerPermissionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      AnswerPermissionRequest()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, AnswerPermissionRequest_Answer>
      _AnswerPermissionRequest_AnswerByTag = {
    3: AnswerPermissionRequest_Answer.optionId,
    4: AnswerPermissionRequest_Answer.cancel,
    0: AnswerPermissionRequest_Answer.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AnswerPermissionRequest',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: AnswerPermissionRequest.$_createMessage)
    ..oo(0, [3, 4])
    ..aOS(1, _omitFieldNames ? '' : 'conversationId')
    ..aOS(2, _omitFieldNames ? '' : 'permissionId')
    ..aOS(3, _omitFieldNames ? '' : 'optionId')
    ..aOM<CancelPermission>(4, _omitFieldNames ? '' : 'cancel',
        subBuilder: CancelPermission.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswerPermissionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswerPermissionRequest copyWith(
          void Function(AnswerPermissionRequest) updates) =>
      super.copyWith((message) => updates(message as AnswerPermissionRequest))
          as AnswerPermissionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use AnswerPermissionRequest() / AnswerPermissionRequest.new instead')
  static AnswerPermissionRequest create() => AnswerPermissionRequest._();
  static $pb.GeneratedMessage $_createMessage() => AnswerPermissionRequest._();
  @$core.override
  AnswerPermissionRequest createEmptyInstance() => AnswerPermissionRequest._();
  @$core.pragma('dart2js:noInline')
  static AnswerPermissionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AnswerPermissionRequest>(
          AnswerPermissionRequest.$_createMessage);
  static AnswerPermissionRequest? _defaultInstance;

  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  AnswerPermissionRequest_Answer whichAnswer() =>
      _AnswerPermissionRequest_AnswerByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  void clearAnswer() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get conversationId => $_getSZ(0);
  @$pb.TagNumber(1)
  set conversationId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConversationId() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversationId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get permissionId => $_getSZ(1);
  @$pb.TagNumber(2)
  set permissionId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPermissionId() => $_has(1);
  @$pb.TagNumber(2)
  void clearPermissionId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get optionId => $_getSZ(2);
  @$pb.TagNumber(3)
  set optionId($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOptionId() => $_has(2);
  @$pb.TagNumber(3)
  void clearOptionId() => $_clearField(3);

  @$pb.TagNumber(4)
  CancelPermission get cancel => $_getN(3);
  @$pb.TagNumber(4)
  set cancel(CancelPermission value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasCancel() => $_has(3);
  @$pb.TagNumber(4)
  void clearCancel() => $_clearField(4);
  @$pb.TagNumber(4)
  CancelPermission ensureCancel() => $_ensure(3);
}

class CancelPermission extends $pb.GeneratedMessage {
  factory CancelPermission() => CancelPermission._();

  CancelPermission._();

  factory CancelPermission.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CancelPermission()..mergeFromBuffer(data, registry);
  factory CancelPermission.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      CancelPermission()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CancelPermission',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: CancelPermission.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CancelPermission clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CancelPermission copyWith(void Function(CancelPermission) updates) =>
      super.copyWith((message) => updates(message as CancelPermission))
          as CancelPermission;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use CancelPermission() / CancelPermission.new instead')
  static CancelPermission create() => CancelPermission._();
  static $pb.GeneratedMessage $_createMessage() => CancelPermission._();
  @$core.override
  CancelPermission createEmptyInstance() => CancelPermission._();
  @$core.pragma('dart2js:noInline')
  static CancelPermission getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CancelPermission>(
          CancelPermission.$_createMessage);
  static CancelPermission? _defaultInstance;
}

class Accepted extends $pb.GeneratedMessage {
  factory Accepted() => Accepted._();

  Accepted._();

  factory Accepted.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Accepted()..mergeFromBuffer(data, registry);
  factory Accepted.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Accepted()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Accepted',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: Accepted.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Accepted clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Accepted copyWith(void Function(Accepted) updates) =>
      super.copyWith((message) => updates(message as Accepted)) as Accepted;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Accepted() / Accepted.new instead')
  static Accepted create() => Accepted._();
  static $pb.GeneratedMessage $_createMessage() => Accepted._();
  @$core.override
  Accepted createEmptyInstance() => Accepted._();
  @$core.pragma('dart2js:noInline')
  static Accepted getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Accepted>(Accepted.$_createMessage);
  static Accepted? _defaultInstance;
}

class Permission extends $pb.GeneratedMessage {
  factory Permission({
    $core.String? id,
    $core.String? toolCallJson,
    $core.Iterable<PermissionOption>? options,
    $core.String? toolCallId,
    $core.String? title,
    $core.String? toolKind,
    $core.String? toolStatus,
    $core.String? rawInputJson,
    $core.Iterable<ToolLocation>? locations,
  }) {
    final result = Permission._();
    if (id != null) result.id = id;
    if (toolCallJson != null) result.toolCallJson = toolCallJson;
    if (options != null) result.options.addAll(options);
    if (toolCallId != null) result.toolCallId = toolCallId;
    if (title != null) result.title = title;
    if (toolKind != null) result.toolKind = toolKind;
    if (toolStatus != null) result.toolStatus = toolStatus;
    if (rawInputJson != null) result.rawInputJson = rawInputJson;
    if (locations != null) result.locations.addAll(locations);
    return result;
  }

  Permission._();

  factory Permission.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Permission()..mergeFromBuffer(data, registry);
  factory Permission.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Permission()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Permission',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: Permission.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'toolCallJson')
    ..pPM<PermissionOption>(3, _omitFieldNames ? '' : 'options',
        subBuilder: PermissionOption.$_createMessage)
    ..aOS(4, _omitFieldNames ? '' : 'toolCallId')
    ..aOS(5, _omitFieldNames ? '' : 'title')
    ..aOS(6, _omitFieldNames ? '' : 'toolKind')
    ..aOS(7, _omitFieldNames ? '' : 'toolStatus')
    ..aOS(8, _omitFieldNames ? '' : 'rawInputJson')
    ..pPM<ToolLocation>(9, _omitFieldNames ? '' : 'locations',
        subBuilder: ToolLocation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Permission clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Permission copyWith(void Function(Permission) updates) =>
      super.copyWith((message) => updates(message as Permission)) as Permission;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Permission() / Permission.new instead')
  static Permission create() => Permission._();
  static $pb.GeneratedMessage $_createMessage() => Permission._();
  @$core.override
  Permission createEmptyInstance() => Permission._();
  @$core.pragma('dart2js:noInline')
  static Permission getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Permission>(Permission.$_createMessage);
  static Permission? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get toolCallJson => $_getSZ(1);
  @$pb.TagNumber(2)
  set toolCallJson($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasToolCallJson() => $_has(1);
  @$pb.TagNumber(2)
  void clearToolCallJson() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<PermissionOption> get options => $_getList(2);

  @$pb.TagNumber(4)
  $core.String get toolCallId => $_getSZ(3);
  @$pb.TagNumber(4)
  set toolCallId($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasToolCallId() => $_has(3);
  @$pb.TagNumber(4)
  void clearToolCallId() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get title => $_getSZ(4);
  @$pb.TagNumber(5)
  set title($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTitle() => $_has(4);
  @$pb.TagNumber(5)
  void clearTitle() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get toolKind => $_getSZ(5);
  @$pb.TagNumber(6)
  set toolKind($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasToolKind() => $_has(5);
  @$pb.TagNumber(6)
  void clearToolKind() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get toolStatus => $_getSZ(6);
  @$pb.TagNumber(7)
  set toolStatus($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasToolStatus() => $_has(6);
  @$pb.TagNumber(7)
  void clearToolStatus() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get rawInputJson => $_getSZ(7);
  @$pb.TagNumber(8)
  set rawInputJson($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRawInputJson() => $_has(7);
  @$pb.TagNumber(8)
  void clearRawInputJson() => $_clearField(8);

  @$pb.TagNumber(9)
  $pb.PbList<ToolLocation> get locations => $_getList(8);
}

class ToolLocation extends $pb.GeneratedMessage {
  factory ToolLocation({
    $core.String? path,
    $core.int? line,
  }) {
    final result = ToolLocation._();
    if (path != null) result.path = path;
    if (line != null) result.line = line;
    return result;
  }

  ToolLocation._();

  factory ToolLocation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolLocation()..mergeFromBuffer(data, registry);
  factory ToolLocation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ToolLocation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ToolLocation',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ToolLocation.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aI(2, _omitFieldNames ? '' : 'line', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolLocation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ToolLocation copyWith(void Function(ToolLocation) updates) =>
      super.copyWith((message) => updates(message as ToolLocation))
          as ToolLocation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ToolLocation() / ToolLocation.new instead')
  static ToolLocation create() => ToolLocation._();
  static $pb.GeneratedMessage $_createMessage() => ToolLocation._();
  @$core.override
  ToolLocation createEmptyInstance() => ToolLocation._();
  @$core.pragma('dart2js:noInline')
  static ToolLocation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ToolLocation>(
          ToolLocation.$_createMessage);
  static ToolLocation? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get line => $_getIZ(1);
  @$pb.TagNumber(2)
  set line($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLine() => $_has(1);
  @$pb.TagNumber(2)
  void clearLine() => $_clearField(2);
}

class PermissionOption extends $pb.GeneratedMessage {
  factory PermissionOption({
    $core.String? id,
    $core.String? label,
    $core.String? kind,
  }) {
    final result = PermissionOption._();
    if (id != null) result.id = id;
    if (label != null) result.label = label;
    if (kind != null) result.kind = kind;
    return result;
  }

  PermissionOption._();

  factory PermissionOption.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionOption()..mergeFromBuffer(data, registry);
  factory PermissionOption.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PermissionOption()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PermissionOption',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: PermissionOption.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'label')
    ..aOS(3, _omitFieldNames ? '' : 'kind')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionOption clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PermissionOption copyWith(void Function(PermissionOption) updates) =>
      super.copyWith((message) => updates(message as PermissionOption))
          as PermissionOption;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PermissionOption() / PermissionOption.new instead')
  static PermissionOption create() => PermissionOption._();
  static $pb.GeneratedMessage $_createMessage() => PermissionOption._();
  @$core.override
  PermissionOption createEmptyInstance() => PermissionOption._();
  @$core.pragma('dart2js:noInline')
  static PermissionOption getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PermissionOption>(
          PermissionOption.$_createMessage);
  static PermissionOption? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get label => $_getSZ(1);
  @$pb.TagNumber(2)
  set label($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLabel() => $_has(1);
  @$pb.TagNumber(2)
  void clearLabel() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get kind => $_getSZ(2);
  @$pb.TagNumber(3)
  set kind($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);
}

class TurnFinished extends $pb.GeneratedMessage {
  factory TurnFinished({
    $core.String? stopReason,
    $core.String? error,
    $fixnum.Int64? elapsedMs,
  }) {
    final result = TurnFinished._();
    if (stopReason != null) result.stopReason = stopReason;
    if (error != null) result.error = error;
    if (elapsedMs != null) result.elapsedMs = elapsedMs;
    return result;
  }

  TurnFinished._();

  factory TurnFinished.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TurnFinished()..mergeFromBuffer(data, registry);
  factory TurnFinished.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TurnFinished()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TurnFinished',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: TurnFinished.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'stopReason')
    ..aOS(2, _omitFieldNames ? '' : 'error')
    ..a<$fixnum.Int64>(
        3, _omitFieldNames ? '' : 'elapsedMs', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TurnFinished clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TurnFinished copyWith(void Function(TurnFinished) updates) =>
      super.copyWith((message) => updates(message as TurnFinished))
          as TurnFinished;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TurnFinished() / TurnFinished.new instead')
  static TurnFinished create() => TurnFinished._();
  static $pb.GeneratedMessage $_createMessage() => TurnFinished._();
  @$core.override
  TurnFinished createEmptyInstance() => TurnFinished._();
  @$core.pragma('dart2js:noInline')
  static TurnFinished getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TurnFinished>(
          TurnFinished.$_createMessage);
  static TurnFinished? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get stopReason => $_getSZ(0);
  @$pb.TagNumber(1)
  set stopReason($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStopReason() => $_has(0);
  @$pb.TagNumber(1)
  void clearStopReason() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get error => $_getSZ(1);
  @$pb.TagNumber(2)
  set error($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasError() => $_has(1);
  @$pb.TagNumber(2)
  void clearError() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get elapsedMs => $_getI64(2);
  @$pb.TagNumber(3)
  set elapsedMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasElapsedMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearElapsedMs() => $_clearField(3);
}

class SubmittedPrompt extends $pb.GeneratedMessage {
  factory SubmittedPrompt({
    $core.String? text,
    $core.bool? steered,
    $core.Iterable<$core.String>? attachments,
  }) {
    final result = SubmittedPrompt._();
    if (text != null) result.text = text;
    if (steered != null) result.steered = steered;
    if (attachments != null) result.attachments.addAll(attachments);
    return result;
  }

  SubmittedPrompt._();

  factory SubmittedPrompt.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SubmittedPrompt()..mergeFromBuffer(data, registry);
  factory SubmittedPrompt.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SubmittedPrompt()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SubmittedPrompt',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: SubmittedPrompt.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..aOB(2, _omitFieldNames ? '' : 'steered')
    ..pPS(3, _omitFieldNames ? '' : 'attachments')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SubmittedPrompt clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SubmittedPrompt copyWith(void Function(SubmittedPrompt) updates) =>
      super.copyWith((message) => updates(message as SubmittedPrompt))
          as SubmittedPrompt;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SubmittedPrompt() / SubmittedPrompt.new instead')
  static SubmittedPrompt create() => SubmittedPrompt._();
  static $pb.GeneratedMessage $_createMessage() => SubmittedPrompt._();
  @$core.override
  SubmittedPrompt createEmptyInstance() => SubmittedPrompt._();
  @$core.pragma('dart2js:noInline')
  static SubmittedPrompt getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SubmittedPrompt>(
          SubmittedPrompt.$_createMessage);
  static SubmittedPrompt? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get steered => $_getBF(1);
  @$pb.TagNumber(2)
  set steered($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSteered() => $_has(1);
  @$pb.TagNumber(2)
  void clearSteered() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get attachments => $_getList(2);
}

class ConversationSnapshot extends $pb.GeneratedMessage {
  factory ConversationSnapshot({
    Conversation? conversation,
    $core.Iterable<Permission>? permissions,
    $core.bool? historyTruncated,
    SessionMetadata? metadata,
    $core.Iterable<Elicitation>? elicitations,
  }) {
    final result = ConversationSnapshot._();
    if (conversation != null) result.conversation = conversation;
    if (permissions != null) result.permissions.addAll(permissions);
    if (historyTruncated != null) result.historyTruncated = historyTruncated;
    if (metadata != null) result.metadata = metadata;
    if (elicitations != null) result.elicitations.addAll(elicitations);
    return result;
  }

  ConversationSnapshot._();

  factory ConversationSnapshot.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationSnapshot()..mergeFromBuffer(data, registry);
  factory ConversationSnapshot.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationSnapshot()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConversationSnapshot',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ConversationSnapshot.$_createMessage)
    ..aOM<Conversation>(1, _omitFieldNames ? '' : 'conversation',
        subBuilder: Conversation.$_createMessage)
    ..pPM<Permission>(2, _omitFieldNames ? '' : 'permissions',
        subBuilder: Permission.$_createMessage)
    ..aOB(3, _omitFieldNames ? '' : 'historyTruncated')
    ..aOM<SessionMetadata>(4, _omitFieldNames ? '' : 'metadata',
        subBuilder: SessionMetadata.$_createMessage)
    ..pPM<Elicitation>(5, _omitFieldNames ? '' : 'elicitations',
        subBuilder: Elicitation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationSnapshot clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationSnapshot copyWith(void Function(ConversationSnapshot) updates) =>
      super.copyWith((message) => updates(message as ConversationSnapshot))
          as ConversationSnapshot;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ConversationSnapshot() / ConversationSnapshot.new instead')
  static ConversationSnapshot create() => ConversationSnapshot._();
  static $pb.GeneratedMessage $_createMessage() => ConversationSnapshot._();
  @$core.override
  ConversationSnapshot createEmptyInstance() => ConversationSnapshot._();
  @$core.pragma('dart2js:noInline')
  static ConversationSnapshot getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConversationSnapshot>(
          ConversationSnapshot.$_createMessage);
  static ConversationSnapshot? _defaultInstance;

  @$pb.TagNumber(1)
  Conversation get conversation => $_getN(0);
  @$pb.TagNumber(1)
  set conversation(Conversation value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasConversation() => $_has(0);
  @$pb.TagNumber(1)
  void clearConversation() => $_clearField(1);
  @$pb.TagNumber(1)
  Conversation ensureConversation() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Permission> get permissions => $_getList(1);

  /// Older transcript events may be evicted from the in-memory replay buffer.
  @$pb.TagNumber(3)
  $core.bool get historyTruncated => $_getBF(2);
  @$pb.TagNumber(3)
  set historyTruncated($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHistoryTruncated() => $_has(2);
  @$pb.TagNumber(3)
  void clearHistoryTruncated() => $_clearField(3);

  @$pb.TagNumber(4)
  SessionMetadata get metadata => $_getN(3);
  @$pb.TagNumber(4)
  set metadata(SessionMetadata value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasMetadata() => $_has(3);
  @$pb.TagNumber(4)
  void clearMetadata() => $_clearField(4);
  @$pb.TagNumber(4)
  SessionMetadata ensureMetadata() => $_ensure(3);

  @$pb.TagNumber(5)
  $pb.PbList<Elicitation> get elicitations => $_getList(4);
}

enum ConversationUpdate_Update {
  snapshot,
  conversation,
  agentUpdateJson,
  permission,
  permissionResolved,
  prompt,
  turnFinished,
  metadata,
  resetReplay,
  elicitation,
  elicitationResolved,
  notSet
}

class ConversationUpdate extends $pb.GeneratedMessage {
  factory ConversationUpdate({
    ConversationSnapshot? snapshot,
    Conversation? conversation,
    $core.String? agentUpdateJson,
    Permission? permission,
    $core.String? permissionResolved,
    SubmittedPrompt? prompt,
    TurnFinished? turnFinished,
    SessionMetadata? metadata,
    $core.bool? resetReplay,
    Elicitation? elicitation,
    $core.String? elicitationResolved,
  }) {
    final result = ConversationUpdate._();
    if (snapshot != null) result.snapshot = snapshot;
    if (conversation != null) result.conversation = conversation;
    if (agentUpdateJson != null) result.agentUpdateJson = agentUpdateJson;
    if (permission != null) result.permission = permission;
    if (permissionResolved != null)
      result.permissionResolved = permissionResolved;
    if (prompt != null) result.prompt = prompt;
    if (turnFinished != null) result.turnFinished = turnFinished;
    if (metadata != null) result.metadata = metadata;
    if (resetReplay != null) result.resetReplay = resetReplay;
    if (elicitation != null) result.elicitation = elicitation;
    if (elicitationResolved != null)
      result.elicitationResolved = elicitationResolved;
    return result;
  }

  ConversationUpdate._();

  factory ConversationUpdate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationUpdate()..mergeFromBuffer(data, registry);
  factory ConversationUpdate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConversationUpdate()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, ConversationUpdate_Update>
      _ConversationUpdate_UpdateByTag = {
    1: ConversationUpdate_Update.snapshot,
    2: ConversationUpdate_Update.conversation,
    3: ConversationUpdate_Update.agentUpdateJson,
    4: ConversationUpdate_Update.permission,
    5: ConversationUpdate_Update.permissionResolved,
    6: ConversationUpdate_Update.prompt,
    7: ConversationUpdate_Update.turnFinished,
    8: ConversationUpdate_Update.metadata,
    9: ConversationUpdate_Update.resetReplay,
    10: ConversationUpdate_Update.elicitation,
    11: ConversationUpdate_Update.elicitationResolved,
    0: ConversationUpdate_Update.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConversationUpdate',
      package:
          const $pb.PackageName(_omitMessageNames ? '' : 'sexyterminal.acp.v1'),
      createEmptyInstance: ConversationUpdate.$_createMessage)
    ..oo(0, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11])
    ..aOM<ConversationSnapshot>(1, _omitFieldNames ? '' : 'snapshot',
        subBuilder: ConversationSnapshot.$_createMessage)
    ..aOM<Conversation>(2, _omitFieldNames ? '' : 'conversation',
        subBuilder: Conversation.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'agentUpdateJson')
    ..aOM<Permission>(4, _omitFieldNames ? '' : 'permission',
        subBuilder: Permission.$_createMessage)
    ..aOS(5, _omitFieldNames ? '' : 'permissionResolved')
    ..aOM<SubmittedPrompt>(6, _omitFieldNames ? '' : 'prompt',
        subBuilder: SubmittedPrompt.$_createMessage)
    ..aOM<TurnFinished>(7, _omitFieldNames ? '' : 'turnFinished',
        subBuilder: TurnFinished.$_createMessage)
    ..aOM<SessionMetadata>(8, _omitFieldNames ? '' : 'metadata',
        subBuilder: SessionMetadata.$_createMessage)
    ..aOB(9, _omitFieldNames ? '' : 'resetReplay')
    ..aOM<Elicitation>(10, _omitFieldNames ? '' : 'elicitation',
        subBuilder: Elicitation.$_createMessage)
    ..aOS(11, _omitFieldNames ? '' : 'elicitationResolved')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationUpdate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConversationUpdate copyWith(void Function(ConversationUpdate) updates) =>
      super.copyWith((message) => updates(message as ConversationUpdate))
          as ConversationUpdate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConversationUpdate() / ConversationUpdate.new instead')
  static ConversationUpdate create() => ConversationUpdate._();
  static $pb.GeneratedMessage $_createMessage() => ConversationUpdate._();
  @$core.override
  ConversationUpdate createEmptyInstance() => ConversationUpdate._();
  @$core.pragma('dart2js:noInline')
  static ConversationUpdate getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConversationUpdate>(
          ConversationUpdate.$_createMessage);
  static ConversationUpdate? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  @$pb.TagNumber(6)
  @$pb.TagNumber(7)
  @$pb.TagNumber(8)
  @$pb.TagNumber(9)
  @$pb.TagNumber(10)
  @$pb.TagNumber(11)
  ConversationUpdate_Update whichUpdate() =>
      _ConversationUpdate_UpdateByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  @$pb.TagNumber(3)
  @$pb.TagNumber(4)
  @$pb.TagNumber(5)
  @$pb.TagNumber(6)
  @$pb.TagNumber(7)
  @$pb.TagNumber(8)
  @$pb.TagNumber(9)
  @$pb.TagNumber(10)
  @$pb.TagNumber(11)
  void clearUpdate() => $_clearField($_whichOneof(0));

  /// Sent at subscription and after lag. Discard the previous local view and
  /// replay the following transcript events before applying live updates.
  @$pb.TagNumber(1)
  ConversationSnapshot get snapshot => $_getN(0);
  @$pb.TagNumber(1)
  set snapshot(ConversationSnapshot value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSnapshot() => $_has(0);
  @$pb.TagNumber(1)
  void clearSnapshot() => $_clearField(1);
  @$pb.TagNumber(1)
  ConversationSnapshot ensureSnapshot() => $_ensure(0);

  @$pb.TagNumber(2)
  Conversation get conversation => $_getN(1);
  @$pb.TagNumber(2)
  set conversation(Conversation value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasConversation() => $_has(1);
  @$pb.TagNumber(2)
  void clearConversation() => $_clearField(2);
  @$pb.TagNumber(2)
  Conversation ensureConversation() => $_ensure(1);

  /// The ACP v1 session/update payload, excluding the outer session ID.
  @$pb.TagNumber(3)
  $core.String get agentUpdateJson => $_getSZ(2);
  @$pb.TagNumber(3)
  set agentUpdateJson($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAgentUpdateJson() => $_has(2);
  @$pb.TagNumber(3)
  void clearAgentUpdateJson() => $_clearField(3);

  @$pb.TagNumber(4)
  Permission get permission => $_getN(3);
  @$pb.TagNumber(4)
  set permission(Permission value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasPermission() => $_has(3);
  @$pb.TagNumber(4)
  void clearPermission() => $_clearField(4);
  @$pb.TagNumber(4)
  Permission ensurePermission() => $_ensure(3);

  @$pb.TagNumber(5)
  $core.String get permissionResolved => $_getSZ(4);
  @$pb.TagNumber(5)
  set permissionResolved($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPermissionResolved() => $_has(4);
  @$pb.TagNumber(5)
  void clearPermissionResolved() => $_clearField(5);

  @$pb.TagNumber(6)
  SubmittedPrompt get prompt => $_getN(5);
  @$pb.TagNumber(6)
  set prompt(SubmittedPrompt value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasPrompt() => $_has(5);
  @$pb.TagNumber(6)
  void clearPrompt() => $_clearField(6);
  @$pb.TagNumber(6)
  SubmittedPrompt ensurePrompt() => $_ensure(5);

  @$pb.TagNumber(7)
  TurnFinished get turnFinished => $_getN(6);
  @$pb.TagNumber(7)
  set turnFinished(TurnFinished value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasTurnFinished() => $_has(6);
  @$pb.TagNumber(7)
  void clearTurnFinished() => $_clearField(7);
  @$pb.TagNumber(7)
  TurnFinished ensureTurnFinished() => $_ensure(6);

  @$pb.TagNumber(8)
  SessionMetadata get metadata => $_getN(7);
  @$pb.TagNumber(8)
  set metadata(SessionMetadata value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasMetadata() => $_has(7);
  @$pb.TagNumber(8)
  void clearMetadata() => $_clearField(8);
  @$pb.TagNumber(8)
  SessionMetadata ensureMetadata() => $_ensure(7);

  @$pb.TagNumber(9)
  $core.bool get resetReplay => $_getBF(8);
  @$pb.TagNumber(9)
  set resetReplay($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasResetReplay() => $_has(8);
  @$pb.TagNumber(9)
  void clearResetReplay() => $_clearField(9);

  @$pb.TagNumber(10)
  Elicitation get elicitation => $_getN(9);
  @$pb.TagNumber(10)
  set elicitation(Elicitation value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasElicitation() => $_has(9);
  @$pb.TagNumber(10)
  void clearElicitation() => $_clearField(10);
  @$pb.TagNumber(10)
  Elicitation ensureElicitation() => $_ensure(9);

  @$pb.TagNumber(11)
  $core.String get elicitationResolved => $_getSZ(10);
  @$pb.TagNumber(11)
  set elicitationResolved($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasElicitationResolved() => $_has(10);
  @$pb.TagNumber(11)
  void clearElicitationResolved() => $_clearField(11);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
