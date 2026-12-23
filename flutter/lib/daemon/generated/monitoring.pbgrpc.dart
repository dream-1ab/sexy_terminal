// This is a generated file - do not edit.
//
// Generated from monitoring.proto.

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

import 'monitoring.pb.dart' as $0;

export 'monitoring.pb.dart';

/// Read-only measurements of the daemon host.
@$pb.GrpcServiceName('sexyterminal.monitoring.v1.SystemMonitor')
class SystemMonitorClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  SystemMonitorClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseFuture<$0.HardwareInfo> getHardwareInfo(
    $0.HardwareInfoRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getHardwareInfo, request, options: options);
  }

  $grpc.ResponseFuture<$0.SystemSnapshot> getSnapshot(
    $0.MonitorRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSnapshot, request, options: options);
  }

  $grpc.ResponseStream<$0.SystemSnapshot> watch(
    $0.MonitorRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$watch, $async.Stream.fromIterable([request]),
        options: options);
  }

  // method descriptors

  static final _$getHardwareInfo =
      $grpc.ClientMethod<$0.HardwareInfoRequest, $0.HardwareInfo>(
          '/sexyterminal.monitoring.v1.SystemMonitor/GetHardwareInfo',
          ($0.HardwareInfoRequest value) => value.writeToBuffer(),
          $0.HardwareInfo.fromBuffer);
  static final _$getSnapshot =
      $grpc.ClientMethod<$0.MonitorRequest, $0.SystemSnapshot>(
          '/sexyterminal.monitoring.v1.SystemMonitor/GetSnapshot',
          ($0.MonitorRequest value) => value.writeToBuffer(),
          $0.SystemSnapshot.fromBuffer);
  static final _$watch =
      $grpc.ClientMethod<$0.MonitorRequest, $0.SystemSnapshot>(
          '/sexyterminal.monitoring.v1.SystemMonitor/Watch',
          ($0.MonitorRequest value) => value.writeToBuffer(),
          $0.SystemSnapshot.fromBuffer);
}

@$pb.GrpcServiceName('sexyterminal.monitoring.v1.SystemMonitor')
abstract class SystemMonitorServiceBase extends $grpc.Service {
  $core.String get $name => 'sexyterminal.monitoring.v1.SystemMonitor';

  SystemMonitorServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.HardwareInfoRequest, $0.HardwareInfo>(
        'GetHardwareInfo',
        getHardwareInfo_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.HardwareInfoRequest.fromBuffer(value),
        ($0.HardwareInfo value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.MonitorRequest, $0.SystemSnapshot>(
        'GetSnapshot',
        getSnapshot_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.MonitorRequest.fromBuffer(value),
        ($0.SystemSnapshot value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.MonitorRequest, $0.SystemSnapshot>(
        'Watch',
        watch_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.MonitorRequest.fromBuffer(value),
        ($0.SystemSnapshot value) => value.writeToBuffer()));
  }

  $async.Future<$0.HardwareInfo> getHardwareInfo_Pre($grpc.ServiceCall $call,
      $async.Future<$0.HardwareInfoRequest> $request) async {
    return getHardwareInfo($call, await $request);
  }

  $async.Future<$0.HardwareInfo> getHardwareInfo(
      $grpc.ServiceCall call, $0.HardwareInfoRequest request);

  $async.Future<$0.SystemSnapshot> getSnapshot_Pre($grpc.ServiceCall $call,
      $async.Future<$0.MonitorRequest> $request) async {
    return getSnapshot($call, await $request);
  }

  $async.Future<$0.SystemSnapshot> getSnapshot(
      $grpc.ServiceCall call, $0.MonitorRequest request);

  $async.Stream<$0.SystemSnapshot> watch_Pre($grpc.ServiceCall $call,
      $async.Future<$0.MonitorRequest> $request) async* {
    yield* watch($call, await $request);
  }

  $async.Stream<$0.SystemSnapshot> watch(
      $grpc.ServiceCall call, $0.MonitorRequest request);
}
