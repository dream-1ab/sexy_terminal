// This is a generated file - do not edit.
//
// Generated from acp.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import 'acp.pb.dart' as $0;

export 'acp.pb.dart';

/// Agent sessions run independently of frontend attachments and workspace profiles.
@$pb.GrpcServiceName('sexyterminal.acp.v1.AgentConversations')
class AgentConversationsClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  AgentConversationsClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseFuture<$0.ListAgentSessionsResponse> listAgentSessions(
    $0.ListAgentSessionsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listAgentSessions, request, options: options);
  }

  /// Resolve a watchable handle without starting the agent session.
  $grpc.ResponseFuture<$0.Conversation> attachAgentSession(
    $0.AgentSessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$attachAgentSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.Conversation> startAgentSession(
    $0.AgentSessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$startAgentSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> stopAgentSession(
    $0.AgentSessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$stopAgentSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.ForkAgentSessionResponse> forkAgentSession(
    $0.AgentSessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$forkAgentSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListAgentsResponse> listAgents(
    $0.ListAgentsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listAgents, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListConversationsResponse> listConversations(
    $0.ListConversationsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listConversations, request, options: options);
  }

  $grpc.ResponseFuture<$0.Conversation> createConversation(
    $0.CreateConversationRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$createConversation, request, options: options);
  }

  $grpc.ResponseFuture<$0.ListWorkspaceAgentsResponse> listWorkspaceAgents(
    $0.ListWorkspaceAgentsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listWorkspaceAgents, request, options: options);
  }

  /// Save or update a tab's reference to an existing agent session.
  $grpc.ResponseFuture<$0.WorkspaceAgent> setWorkspaceAgent(
    $0.SetWorkspaceAgentRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$setWorkspaceAgent, request, options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> removeWorkspaceAgent(
    $0.WorkspaceAgentRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$removeWorkspaceAgent, request, options: options);
  }

  $grpc.ResponseStream<$0.ConversationUpdate> watchConversation(
    $0.ConversationRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$watchConversation, $async.Stream.fromIterable([request]),
        options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> setSessionMode(
    $0.SetSessionModeRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$setSessionMode, request, options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> setSessionConfigOption(
    $0.SetSessionConfigOptionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$setSessionConfigOption, request,
        options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> sendPrompt(
    $0.SendPromptRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$sendPrompt, request, options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> answerElicitation(
    $0.AnswerElicitationRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$answerElicitation, request, options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> answerPermission(
    $0.AnswerPermissionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$answerPermission, request, options: options);
  }

  $grpc.ResponseFuture<$0.Accepted> cancelTurn(
    $0.ConversationRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$cancelTurn, request, options: options);
  }

  // method descriptors

  static final _$listAgentSessions = $grpc.ClientMethod<
          $0.ListAgentSessionsRequest, $0.ListAgentSessionsResponse>(
      '/sexyterminal.acp.v1.AgentConversations/ListAgentSessions',
      ($0.ListAgentSessionsRequest value) => value.writeToBuffer(),
      $0.ListAgentSessionsResponse.fromBuffer);
  static final _$attachAgentSession =
      $grpc.ClientMethod<$0.AgentSessionRef, $0.Conversation>(
          '/sexyterminal.acp.v1.AgentConversations/AttachAgentSession',
          ($0.AgentSessionRef value) => value.writeToBuffer(),
          $0.Conversation.fromBuffer);
  static final _$startAgentSession =
      $grpc.ClientMethod<$0.AgentSessionRef, $0.Conversation>(
          '/sexyterminal.acp.v1.AgentConversations/StartAgentSession',
          ($0.AgentSessionRef value) => value.writeToBuffer(),
          $0.Conversation.fromBuffer);
  static final _$stopAgentSession =
      $grpc.ClientMethod<$0.AgentSessionRef, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/StopAgentSession',
          ($0.AgentSessionRef value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
  static final _$forkAgentSession =
      $grpc.ClientMethod<$0.AgentSessionRef, $0.ForkAgentSessionResponse>(
          '/sexyterminal.acp.v1.AgentConversations/ForkAgentSession',
          ($0.AgentSessionRef value) => value.writeToBuffer(),
          $0.ForkAgentSessionResponse.fromBuffer);
  static final _$listAgents =
      $grpc.ClientMethod<$0.ListAgentsRequest, $0.ListAgentsResponse>(
          '/sexyterminal.acp.v1.AgentConversations/ListAgents',
          ($0.ListAgentsRequest value) => value.writeToBuffer(),
          $0.ListAgentsResponse.fromBuffer);
  static final _$listConversations = $grpc.ClientMethod<
          $0.ListConversationsRequest, $0.ListConversationsResponse>(
      '/sexyterminal.acp.v1.AgentConversations/ListConversations',
      ($0.ListConversationsRequest value) => value.writeToBuffer(),
      $0.ListConversationsResponse.fromBuffer);
  static final _$createConversation =
      $grpc.ClientMethod<$0.CreateConversationRequest, $0.Conversation>(
          '/sexyterminal.acp.v1.AgentConversations/CreateConversation',
          ($0.CreateConversationRequest value) => value.writeToBuffer(),
          $0.Conversation.fromBuffer);
  static final _$listWorkspaceAgents = $grpc.ClientMethod<
          $0.ListWorkspaceAgentsRequest, $0.ListWorkspaceAgentsResponse>(
      '/sexyterminal.acp.v1.AgentConversations/ListWorkspaceAgents',
      ($0.ListWorkspaceAgentsRequest value) => value.writeToBuffer(),
      $0.ListWorkspaceAgentsResponse.fromBuffer);
  static final _$setWorkspaceAgent =
      $grpc.ClientMethod<$0.SetWorkspaceAgentRequest, $0.WorkspaceAgent>(
          '/sexyterminal.acp.v1.AgentConversations/SetWorkspaceAgent',
          ($0.SetWorkspaceAgentRequest value) => value.writeToBuffer(),
          $0.WorkspaceAgent.fromBuffer);
  static final _$removeWorkspaceAgent =
      $grpc.ClientMethod<$0.WorkspaceAgentRef, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/RemoveWorkspaceAgent',
          ($0.WorkspaceAgentRef value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
  static final _$watchConversation =
      $grpc.ClientMethod<$0.ConversationRef, $0.ConversationUpdate>(
          '/sexyterminal.acp.v1.AgentConversations/WatchConversation',
          ($0.ConversationRef value) => value.writeToBuffer(),
          $0.ConversationUpdate.fromBuffer);
  static final _$setSessionMode =
      $grpc.ClientMethod<$0.SetSessionModeRequest, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/SetSessionMode',
          ($0.SetSessionModeRequest value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
  static final _$setSessionConfigOption =
      $grpc.ClientMethod<$0.SetSessionConfigOptionRequest, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/SetSessionConfigOption',
          ($0.SetSessionConfigOptionRequest value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
  static final _$sendPrompt =
      $grpc.ClientMethod<$0.SendPromptRequest, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/SendPrompt',
          ($0.SendPromptRequest value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
  static final _$answerElicitation =
      $grpc.ClientMethod<$0.AnswerElicitationRequest, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/AnswerElicitation',
          ($0.AnswerElicitationRequest value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
  static final _$answerPermission =
      $grpc.ClientMethod<$0.AnswerPermissionRequest, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/AnswerPermission',
          ($0.AnswerPermissionRequest value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
  static final _$cancelTurn =
      $grpc.ClientMethod<$0.ConversationRef, $0.Accepted>(
          '/sexyterminal.acp.v1.AgentConversations/CancelTurn',
          ($0.ConversationRef value) => value.writeToBuffer(),
          $0.Accepted.fromBuffer);
}

@$pb.GrpcServiceName('sexyterminal.acp.v1.AgentConversations')
abstract class AgentConversationsServiceBase extends $grpc.Service {
  $core.String get $name => 'sexyterminal.acp.v1.AgentConversations';

  AgentConversationsServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.ListAgentSessionsRequest,
            $0.ListAgentSessionsResponse>(
        'ListAgentSessions',
        listAgentSessions_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.ListAgentSessionsRequest.fromBuffer(value),
        ($0.ListAgentSessionsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AgentSessionRef, $0.Conversation>(
        'AttachAgentSession',
        attachAgentSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.AgentSessionRef.fromBuffer(value),
        ($0.Conversation value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AgentSessionRef, $0.Conversation>(
        'StartAgentSession',
        startAgentSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.AgentSessionRef.fromBuffer(value),
        ($0.Conversation value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AgentSessionRef, $0.Accepted>(
        'StopAgentSession',
        stopAgentSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.AgentSessionRef.fromBuffer(value),
        ($0.Accepted value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.AgentSessionRef, $0.ForkAgentSessionResponse>(
            'ForkAgentSession',
            forkAgentSession_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.AgentSessionRef.fromBuffer(value),
            ($0.ForkAgentSessionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ListAgentsRequest, $0.ListAgentsResponse>(
        'ListAgents',
        listAgents_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ListAgentsRequest.fromBuffer(value),
        ($0.ListAgentsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ListConversationsRequest,
            $0.ListConversationsResponse>(
        'ListConversations',
        listConversations_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.ListConversationsRequest.fromBuffer(value),
        ($0.ListConversationsResponse value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.CreateConversationRequest, $0.Conversation>(
            'CreateConversation',
            createConversation_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.CreateConversationRequest.fromBuffer(value),
            ($0.Conversation value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ListWorkspaceAgentsRequest,
            $0.ListWorkspaceAgentsResponse>(
        'ListWorkspaceAgents',
        listWorkspaceAgents_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.ListWorkspaceAgentsRequest.fromBuffer(value),
        ($0.ListWorkspaceAgentsResponse value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.SetWorkspaceAgentRequest, $0.WorkspaceAgent>(
            'SetWorkspaceAgent',
            setWorkspaceAgent_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.SetWorkspaceAgentRequest.fromBuffer(value),
            ($0.WorkspaceAgent value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.WorkspaceAgentRef, $0.Accepted>(
        'RemoveWorkspaceAgent',
        removeWorkspaceAgent_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.WorkspaceAgentRef.fromBuffer(value),
        ($0.Accepted value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConversationRef, $0.ConversationUpdate>(
        'WatchConversation',
        watchConversation_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.ConversationRef.fromBuffer(value),
        ($0.ConversationUpdate value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SetSessionModeRequest, $0.Accepted>(
        'SetSessionMode',
        setSessionMode_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.SetSessionModeRequest.fromBuffer(value),
        ($0.Accepted value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.SetSessionConfigOptionRequest, $0.Accepted>(
            'SetSessionConfigOption',
            setSessionConfigOption_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.SetSessionConfigOptionRequest.fromBuffer(value),
            ($0.Accepted value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SendPromptRequest, $0.Accepted>(
        'SendPrompt',
        sendPrompt_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SendPromptRequest.fromBuffer(value),
        ($0.Accepted value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AnswerElicitationRequest, $0.Accepted>(
        'AnswerElicitation',
        answerElicitation_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.AnswerElicitationRequest.fromBuffer(value),
        ($0.Accepted value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AnswerPermissionRequest, $0.Accepted>(
        'AnswerPermission',
        answerPermission_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.AnswerPermissionRequest.fromBuffer(value),
        ($0.Accepted value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConversationRef, $0.Accepted>(
        'CancelTurn',
        cancelTurn_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConversationRef.fromBuffer(value),
        ($0.Accepted value) => value.writeToBuffer()));
  }

  $async.Future<$0.ListAgentSessionsResponse> listAgentSessions_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.ListAgentSessionsRequest> $request) async {
    return listAgentSessions($call, await $request);
  }

  $async.Future<$0.ListAgentSessionsResponse> listAgentSessions(
      $grpc.ServiceCall call, $0.ListAgentSessionsRequest request);

  $async.Future<$0.Conversation> attachAgentSession_Pre($grpc.ServiceCall $call,
      $async.Future<$0.AgentSessionRef> $request) async {
    return attachAgentSession($call, await $request);
  }

  $async.Future<$0.Conversation> attachAgentSession(
      $grpc.ServiceCall call, $0.AgentSessionRef request);

  $async.Future<$0.Conversation> startAgentSession_Pre($grpc.ServiceCall $call,
      $async.Future<$0.AgentSessionRef> $request) async {
    return startAgentSession($call, await $request);
  }

  $async.Future<$0.Conversation> startAgentSession(
      $grpc.ServiceCall call, $0.AgentSessionRef request);

  $async.Future<$0.Accepted> stopAgentSession_Pre($grpc.ServiceCall $call,
      $async.Future<$0.AgentSessionRef> $request) async {
    return stopAgentSession($call, await $request);
  }

  $async.Future<$0.Accepted> stopAgentSession(
      $grpc.ServiceCall call, $0.AgentSessionRef request);

  $async.Future<$0.ForkAgentSessionResponse> forkAgentSession_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.AgentSessionRef> $request) async {
    return forkAgentSession($call, await $request);
  }

  $async.Future<$0.ForkAgentSessionResponse> forkAgentSession(
      $grpc.ServiceCall call, $0.AgentSessionRef request);

  $async.Future<$0.ListAgentsResponse> listAgents_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ListAgentsRequest> $request) async {
    return listAgents($call, await $request);
  }

  $async.Future<$0.ListAgentsResponse> listAgents(
      $grpc.ServiceCall call, $0.ListAgentsRequest request);

  $async.Future<$0.ListConversationsResponse> listConversations_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.ListConversationsRequest> $request) async {
    return listConversations($call, await $request);
  }

  $async.Future<$0.ListConversationsResponse> listConversations(
      $grpc.ServiceCall call, $0.ListConversationsRequest request);

  $async.Future<$0.Conversation> createConversation_Pre($grpc.ServiceCall $call,
      $async.Future<$0.CreateConversationRequest> $request) async {
    return createConversation($call, await $request);
  }

  $async.Future<$0.Conversation> createConversation(
      $grpc.ServiceCall call, $0.CreateConversationRequest request);

  $async.Future<$0.ListWorkspaceAgentsResponse> listWorkspaceAgents_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.ListWorkspaceAgentsRequest> $request) async {
    return listWorkspaceAgents($call, await $request);
  }

  $async.Future<$0.ListWorkspaceAgentsResponse> listWorkspaceAgents(
      $grpc.ServiceCall call, $0.ListWorkspaceAgentsRequest request);

  $async.Future<$0.WorkspaceAgent> setWorkspaceAgent_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.SetWorkspaceAgentRequest> $request) async {
    return setWorkspaceAgent($call, await $request);
  }

  $async.Future<$0.WorkspaceAgent> setWorkspaceAgent(
      $grpc.ServiceCall call, $0.SetWorkspaceAgentRequest request);

  $async.Future<$0.Accepted> removeWorkspaceAgent_Pre($grpc.ServiceCall $call,
      $async.Future<$0.WorkspaceAgentRef> $request) async {
    return removeWorkspaceAgent($call, await $request);
  }

  $async.Future<$0.Accepted> removeWorkspaceAgent(
      $grpc.ServiceCall call, $0.WorkspaceAgentRef request);

  $async.Stream<$0.ConversationUpdate> watchConversation_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.ConversationRef> $request) async* {
    yield* watchConversation($call, await $request);
  }

  $async.Stream<$0.ConversationUpdate> watchConversation(
      $grpc.ServiceCall call, $0.ConversationRef request);

  $async.Future<$0.Accepted> setSessionMode_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SetSessionModeRequest> $request) async {
    return setSessionMode($call, await $request);
  }

  $async.Future<$0.Accepted> setSessionMode(
      $grpc.ServiceCall call, $0.SetSessionModeRequest request);

  $async.Future<$0.Accepted> setSessionConfigOption_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SetSessionConfigOptionRequest> $request) async {
    return setSessionConfigOption($call, await $request);
  }

  $async.Future<$0.Accepted> setSessionConfigOption(
      $grpc.ServiceCall call, $0.SetSessionConfigOptionRequest request);

  $async.Future<$0.Accepted> sendPrompt_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SendPromptRequest> $request) async {
    return sendPrompt($call, await $request);
  }

  $async.Future<$0.Accepted> sendPrompt(
      $grpc.ServiceCall call, $0.SendPromptRequest request);

  $async.Future<$0.Accepted> answerElicitation_Pre($grpc.ServiceCall $call,
      $async.Future<$0.AnswerElicitationRequest> $request) async {
    return answerElicitation($call, await $request);
  }

  $async.Future<$0.Accepted> answerElicitation(
      $grpc.ServiceCall call, $0.AnswerElicitationRequest request);

  $async.Future<$0.Accepted> answerPermission_Pre($grpc.ServiceCall $call,
      $async.Future<$0.AnswerPermissionRequest> $request) async {
    return answerPermission($call, await $request);
  }

  $async.Future<$0.Accepted> answerPermission(
      $grpc.ServiceCall call, $0.AnswerPermissionRequest request);

  $async.Future<$0.Accepted> cancelTurn_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ConversationRef> $request) async {
    return cancelTurn($call, await $request);
  }

  $async.Future<$0.Accepted> cancelTurn(
      $grpc.ServiceCall call, $0.ConversationRef request);
}
