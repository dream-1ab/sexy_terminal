// This is a generated file - do not edit.
//
// Generated from terminal.proto.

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

import 'terminal.pb.dart' as $0;

export 'terminal.pb.dart';

@$pb.GrpcServiceName('sexyterminal.v1.TerminalDaemon')
class TerminalDaemonClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  TerminalDaemonClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseFuture<$0.DaemonStatus> status(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$status, request, options: options);
  }

  /// Register this daemon for the current user's login. Keep live sessions.
  $grpc.ResponseFuture<$0.DaemonLifecycleStatus> installDaemon(
    $0.DaemonInstallRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$installDaemon, request, options: options);
  }

  /// Remove login startup and request graceful shutdown after the response.
  /// Managed executables and workspace files are retained.
  $grpc.ResponseFuture<$0.DaemonLifecycleStatus> uninstallDaemon(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$uninstallDaemon, request, options: options);
  }

  $grpc.ResponseFuture<$0.DaemonLifecycleStatus> getDaemonLifecycleStatus(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getDaemonLifecycleStatus, request,
        options: options);
  }

  $grpc.ResponseFuture<$0.Empty> stop(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$stop, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> createWorkspace(
    $0.WorkspaceRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$createWorkspace, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> renameWorkspace(
    $0.RenameWorkspaceRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$renameWorkspace, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteWorkspace(
    $0.WorkspaceRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteWorkspace, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> updateWorkspaceMetadata(
    $0.UpdateWorkspaceMetadataRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$updateWorkspaceMetadata, request,
        options: options);
  }

  $grpc.ResponseFuture<$0.Empty> updateSessionMetadata(
    $0.UpdateSessionMetadataRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$updateSessionMetadata, request, options: options);
  }

  $grpc.ResponseFuture<$0.SessionList> list(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$list, request, options: options);
  }

  $grpc.ResponseStream<$0.ChangeNotice> watchChanges(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$watchChanges, $async.Stream.fromIterable([request]),
        options: options);
  }

  $grpc.ResponseFuture<$0.SessionInfo> create(
    $0.CreateSession request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$create, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> stopSession(
    $0.SessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$stopSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> restartSession(
    $0.SessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$restartSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.SessionInfo> renameSession(
    $0.RenameSessionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$renameSession, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> remove(
    $0.SessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$remove, request, options: options);
  }

  $grpc.ResponseFuture<$0.SessionSettings> getSessionProfile(
    $0.SessionRef request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSessionProfile, request, options: options);
  }

  $grpc.ResponseFuture<$0.SessionSettings> updateSessionProfile(
    $0.SessionSettings request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$updateSessionProfile, request, options: options);
  }

  $grpc.ResponseFuture<$0.ScrollbackPage> getScrollback(
    $0.ScrollbackRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getScrollback, request, options: options);
  }

  $grpc.ResponseStream<$0.ScreenUpdate> attach(
    $async.Stream<$0.AttachRequest> request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$attach, request, options: options);
  }

  // method descriptors

  static final _$status = $grpc.ClientMethod<$0.Empty, $0.DaemonStatus>(
      '/sexyterminal.v1.TerminalDaemon/Status',
      ($0.Empty value) => value.writeToBuffer(),
      $0.DaemonStatus.fromBuffer);
  static final _$installDaemon =
      $grpc.ClientMethod<$0.DaemonInstallRequest, $0.DaemonLifecycleStatus>(
          '/sexyterminal.v1.TerminalDaemon/InstallDaemon',
          ($0.DaemonInstallRequest value) => value.writeToBuffer(),
          $0.DaemonLifecycleStatus.fromBuffer);
  static final _$uninstallDaemon =
      $grpc.ClientMethod<$0.Empty, $0.DaemonLifecycleStatus>(
          '/sexyterminal.v1.TerminalDaemon/UninstallDaemon',
          ($0.Empty value) => value.writeToBuffer(),
          $0.DaemonLifecycleStatus.fromBuffer);
  static final _$getDaemonLifecycleStatus =
      $grpc.ClientMethod<$0.Empty, $0.DaemonLifecycleStatus>(
          '/sexyterminal.v1.TerminalDaemon/GetDaemonLifecycleStatus',
          ($0.Empty value) => value.writeToBuffer(),
          $0.DaemonLifecycleStatus.fromBuffer);
  static final _$stop = $grpc.ClientMethod<$0.Empty, $0.Empty>(
      '/sexyterminal.v1.TerminalDaemon/Stop',
      ($0.Empty value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$createWorkspace =
      $grpc.ClientMethod<$0.WorkspaceRef, $0.Empty>(
          '/sexyterminal.v1.TerminalDaemon/CreateWorkspace',
          ($0.WorkspaceRef value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$renameWorkspace =
      $grpc.ClientMethod<$0.RenameWorkspaceRequest, $0.Empty>(
          '/sexyterminal.v1.TerminalDaemon/RenameWorkspace',
          ($0.RenameWorkspaceRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$deleteWorkspace =
      $grpc.ClientMethod<$0.WorkspaceRef, $0.Empty>(
          '/sexyterminal.v1.TerminalDaemon/DeleteWorkspace',
          ($0.WorkspaceRef value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$updateWorkspaceMetadata =
      $grpc.ClientMethod<$0.UpdateWorkspaceMetadataRequest, $0.Empty>(
          '/sexyterminal.v1.TerminalDaemon/UpdateWorkspaceMetadata',
          ($0.UpdateWorkspaceMetadataRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$updateSessionMetadata =
      $grpc.ClientMethod<$0.UpdateSessionMetadataRequest, $0.Empty>(
          '/sexyterminal.v1.TerminalDaemon/UpdateSessionMetadata',
          ($0.UpdateSessionMetadataRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$list = $grpc.ClientMethod<$0.Empty, $0.SessionList>(
      '/sexyterminal.v1.TerminalDaemon/List',
      ($0.Empty value) => value.writeToBuffer(),
      $0.SessionList.fromBuffer);
  static final _$watchChanges = $grpc.ClientMethod<$0.Empty, $0.ChangeNotice>(
      '/sexyterminal.v1.TerminalDaemon/WatchChanges',
      ($0.Empty value) => value.writeToBuffer(),
      $0.ChangeNotice.fromBuffer);
  static final _$create = $grpc.ClientMethod<$0.CreateSession, $0.SessionInfo>(
      '/sexyterminal.v1.TerminalDaemon/Create',
      ($0.CreateSession value) => value.writeToBuffer(),
      $0.SessionInfo.fromBuffer);
  static final _$stopSession = $grpc.ClientMethod<$0.SessionRef, $0.Empty>(
      '/sexyterminal.v1.TerminalDaemon/StopSession',
      ($0.SessionRef value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$restartSession = $grpc.ClientMethod<$0.SessionRef, $0.Empty>(
      '/sexyterminal.v1.TerminalDaemon/RestartSession',
      ($0.SessionRef value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$renameSession =
      $grpc.ClientMethod<$0.RenameSessionRequest, $0.SessionInfo>(
          '/sexyterminal.v1.TerminalDaemon/RenameSession',
          ($0.RenameSessionRequest value) => value.writeToBuffer(),
          $0.SessionInfo.fromBuffer);
  static final _$remove = $grpc.ClientMethod<$0.SessionRef, $0.Empty>(
      '/sexyterminal.v1.TerminalDaemon/Remove',
      ($0.SessionRef value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$getSessionProfile =
      $grpc.ClientMethod<$0.SessionRef, $0.SessionSettings>(
          '/sexyterminal.v1.TerminalDaemon/GetSessionProfile',
          ($0.SessionRef value) => value.writeToBuffer(),
          $0.SessionSettings.fromBuffer);
  static final _$updateSessionProfile =
      $grpc.ClientMethod<$0.SessionSettings, $0.SessionSettings>(
          '/sexyterminal.v1.TerminalDaemon/UpdateSessionProfile',
          ($0.SessionSettings value) => value.writeToBuffer(),
          $0.SessionSettings.fromBuffer);
  static final _$getScrollback =
      $grpc.ClientMethod<$0.ScrollbackRequest, $0.ScrollbackPage>(
          '/sexyterminal.v1.TerminalDaemon/GetScrollback',
          ($0.ScrollbackRequest value) => value.writeToBuffer(),
          $0.ScrollbackPage.fromBuffer);
  static final _$attach = $grpc.ClientMethod<$0.AttachRequest, $0.ScreenUpdate>(
      '/sexyterminal.v1.TerminalDaemon/Attach',
      ($0.AttachRequest value) => value.writeToBuffer(),
      $0.ScreenUpdate.fromBuffer);
}

@$pb.GrpcServiceName('sexyterminal.v1.TerminalDaemon')
abstract class TerminalDaemonServiceBase extends $grpc.Service {
  $core.String get $name => 'sexyterminal.v1.TerminalDaemon';

  TerminalDaemonServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.DaemonStatus>(
        'Status',
        status_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.DaemonStatus value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.DaemonInstallRequest, $0.DaemonLifecycleStatus>(
            'InstallDaemon',
            installDaemon_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.DaemonInstallRequest.fromBuffer(value),
            ($0.DaemonLifecycleStatus value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.DaemonLifecycleStatus>(
        'UninstallDaemon',
        uninstallDaemon_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.DaemonLifecycleStatus value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.DaemonLifecycleStatus>(
        'GetDaemonLifecycleStatus',
        getDaemonLifecycleStatus_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.DaemonLifecycleStatus value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.Empty>(
        'Stop',
        stop_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.WorkspaceRef, $0.Empty>(
        'CreateWorkspace',
        createWorkspace_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.WorkspaceRef.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RenameWorkspaceRequest, $0.Empty>(
        'RenameWorkspace',
        renameWorkspace_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.RenameWorkspaceRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.WorkspaceRef, $0.Empty>(
        'DeleteWorkspace',
        deleteWorkspace_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.WorkspaceRef.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UpdateWorkspaceMetadataRequest, $0.Empty>(
        'UpdateWorkspaceMetadata',
        updateWorkspaceMetadata_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.UpdateWorkspaceMetadataRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UpdateSessionMetadataRequest, $0.Empty>(
        'UpdateSessionMetadata',
        updateSessionMetadata_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.UpdateSessionMetadataRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.SessionList>(
        'List',
        list_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.SessionList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ChangeNotice>(
        'WatchChanges',
        watchChanges_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ChangeNotice value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.CreateSession, $0.SessionInfo>(
        'Create',
        create_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.CreateSession.fromBuffer(value),
        ($0.SessionInfo value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SessionRef, $0.Empty>(
        'StopSession',
        stopSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SessionRef.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SessionRef, $0.Empty>(
        'RestartSession',
        restartSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SessionRef.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RenameSessionRequest, $0.SessionInfo>(
        'RenameSession',
        renameSession_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.RenameSessionRequest.fromBuffer(value),
        ($0.SessionInfo value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SessionRef, $0.Empty>(
        'Remove',
        remove_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SessionRef.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SessionRef, $0.SessionSettings>(
        'GetSessionProfile',
        getSessionProfile_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SessionRef.fromBuffer(value),
        ($0.SessionSettings value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SessionSettings, $0.SessionSettings>(
        'UpdateSessionProfile',
        updateSessionProfile_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SessionSettings.fromBuffer(value),
        ($0.SessionSettings value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ScrollbackRequest, $0.ScrollbackPage>(
        'GetScrollback',
        getScrollback_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ScrollbackRequest.fromBuffer(value),
        ($0.ScrollbackPage value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AttachRequest, $0.ScreenUpdate>(
        'Attach',
        attach,
        true,
        true,
        ($core.List<$core.int> value) => $0.AttachRequest.fromBuffer(value),
        ($0.ScreenUpdate value) => value.writeToBuffer()));
  }

  $async.Future<$0.DaemonStatus> status_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return status($call, await $request);
  }

  $async.Future<$0.DaemonStatus> status(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.DaemonLifecycleStatus> installDaemon_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.DaemonInstallRequest> $request) async {
    return installDaemon($call, await $request);
  }

  $async.Future<$0.DaemonLifecycleStatus> installDaemon(
      $grpc.ServiceCall call, $0.DaemonInstallRequest request);

  $async.Future<$0.DaemonLifecycleStatus> uninstallDaemon_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return uninstallDaemon($call, await $request);
  }

  $async.Future<$0.DaemonLifecycleStatus> uninstallDaemon(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.DaemonLifecycleStatus> getDaemonLifecycleStatus_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return getDaemonLifecycleStatus($call, await $request);
  }

  $async.Future<$0.DaemonLifecycleStatus> getDaemonLifecycleStatus(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Empty> stop_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return stop($call, await $request);
  }

  $async.Future<$0.Empty> stop($grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Empty> createWorkspace_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.WorkspaceRef> $request) async {
    return createWorkspace($call, await $request);
  }

  $async.Future<$0.Empty> createWorkspace(
      $grpc.ServiceCall call, $0.WorkspaceRef request);

  $async.Future<$0.Empty> renameWorkspace_Pre($grpc.ServiceCall $call,
      $async.Future<$0.RenameWorkspaceRequest> $request) async {
    return renameWorkspace($call, await $request);
  }

  $async.Future<$0.Empty> renameWorkspace(
      $grpc.ServiceCall call, $0.RenameWorkspaceRequest request);

  $async.Future<$0.Empty> deleteWorkspace_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.WorkspaceRef> $request) async {
    return deleteWorkspace($call, await $request);
  }

  $async.Future<$0.Empty> deleteWorkspace(
      $grpc.ServiceCall call, $0.WorkspaceRef request);

  $async.Future<$0.Empty> updateWorkspaceMetadata_Pre($grpc.ServiceCall $call,
      $async.Future<$0.UpdateWorkspaceMetadataRequest> $request) async {
    return updateWorkspaceMetadata($call, await $request);
  }

  $async.Future<$0.Empty> updateWorkspaceMetadata(
      $grpc.ServiceCall call, $0.UpdateWorkspaceMetadataRequest request);

  $async.Future<$0.Empty> updateSessionMetadata_Pre($grpc.ServiceCall $call,
      $async.Future<$0.UpdateSessionMetadataRequest> $request) async {
    return updateSessionMetadata($call, await $request);
  }

  $async.Future<$0.Empty> updateSessionMetadata(
      $grpc.ServiceCall call, $0.UpdateSessionMetadataRequest request);

  $async.Future<$0.SessionList> list_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return list($call, await $request);
  }

  $async.Future<$0.SessionList> list($grpc.ServiceCall call, $0.Empty request);

  $async.Stream<$0.ChangeNotice> watchChanges_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async* {
    yield* watchChanges($call, await $request);
  }

  $async.Stream<$0.ChangeNotice> watchChanges(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.SessionInfo> create_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.CreateSession> $request) async {
    return create($call, await $request);
  }

  $async.Future<$0.SessionInfo> create(
      $grpc.ServiceCall call, $0.CreateSession request);

  $async.Future<$0.Empty> stopSession_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SessionRef> $request) async {
    return stopSession($call, await $request);
  }

  $async.Future<$0.Empty> stopSession(
      $grpc.ServiceCall call, $0.SessionRef request);

  $async.Future<$0.Empty> restartSession_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SessionRef> $request) async {
    return restartSession($call, await $request);
  }

  $async.Future<$0.Empty> restartSession(
      $grpc.ServiceCall call, $0.SessionRef request);

  $async.Future<$0.SessionInfo> renameSession_Pre($grpc.ServiceCall $call,
      $async.Future<$0.RenameSessionRequest> $request) async {
    return renameSession($call, await $request);
  }

  $async.Future<$0.SessionInfo> renameSession(
      $grpc.ServiceCall call, $0.RenameSessionRequest request);

  $async.Future<$0.Empty> remove_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SessionRef> $request) async {
    return remove($call, await $request);
  }

  $async.Future<$0.Empty> remove($grpc.ServiceCall call, $0.SessionRef request);

  $async.Future<$0.SessionSettings> getSessionProfile_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SessionRef> $request) async {
    return getSessionProfile($call, await $request);
  }

  $async.Future<$0.SessionSettings> getSessionProfile(
      $grpc.ServiceCall call, $0.SessionRef request);

  $async.Future<$0.SessionSettings> updateSessionProfile_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.SessionSettings> $request) async {
    return updateSessionProfile($call, await $request);
  }

  $async.Future<$0.SessionSettings> updateSessionProfile(
      $grpc.ServiceCall call, $0.SessionSettings request);

  $async.Future<$0.ScrollbackPage> getScrollback_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ScrollbackRequest> $request) async {
    return getScrollback($call, await $request);
  }

  $async.Future<$0.ScrollbackPage> getScrollback(
      $grpc.ServiceCall call, $0.ScrollbackRequest request);

  $async.Stream<$0.ScreenUpdate> attach(
      $grpc.ServiceCall call, $async.Stream<$0.AttachRequest> request);
}
