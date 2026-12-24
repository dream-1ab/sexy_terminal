// This is a generated file - do not edit.
//
// Generated from filesystem.proto.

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

import 'filesystem.pb.dart' as $0;

export 'filesystem.pb.dart';

@$pb.GrpcServiceName('sexyterminal.filesystem.v1.FileSystem')
class FileSystemClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  FileSystemClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseFuture<$0.LocationsResponse> locations(
    $0.LocationsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$locations, request, options: options);
  }

  $grpc.ResponseStream<$0.DirectoryEntry> listDirectory(
    $0.PathRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$listDirectory, $async.Stream.fromIterable([request]),
        options: options);
  }

  $grpc.ResponseFuture<$0.FileMetadata> stat(
    $0.PathRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$stat, request, options: options);
  }

  $grpc.ResponseFuture<$0.MutationResponse> createDirectory(
    $0.CreateDirectoryRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$createDirectory, request, options: options);
  }

  $grpc.ResponseFuture<$0.MutationResponse> copy(
    $0.CopyRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$copy, request, options: options);
  }

  $grpc.ResponseFuture<$0.MutationResponse> move(
    $0.MoveRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$move, request, options: options);
  }

  $grpc.ResponseFuture<$0.MutationResponse> remove(
    $0.RemoveRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$remove, request, options: options);
  }

  /// Clients write full downloads to a local .part file and rename after successful EOF.
  $grpc.ResponseStream<$0.FileChunk> download(
    $0.DownloadRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$download, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// The server stages uploads in a .part file beside the destination.
  $grpc.ResponseFuture<$0.UploadResponse> upload(
    $async.Stream<$0.UploadRequest> request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$upload, request, options: options).single;
  }

  // method descriptors

  static final _$locations =
      $grpc.ClientMethod<$0.LocationsRequest, $0.LocationsResponse>(
          '/sexyterminal.filesystem.v1.FileSystem/Locations',
          ($0.LocationsRequest value) => value.writeToBuffer(),
          $0.LocationsResponse.fromBuffer);
  static final _$listDirectory =
      $grpc.ClientMethod<$0.PathRequest, $0.DirectoryEntry>(
          '/sexyterminal.filesystem.v1.FileSystem/ListDirectory',
          ($0.PathRequest value) => value.writeToBuffer(),
          $0.DirectoryEntry.fromBuffer);
  static final _$stat = $grpc.ClientMethod<$0.PathRequest, $0.FileMetadata>(
      '/sexyterminal.filesystem.v1.FileSystem/Stat',
      ($0.PathRequest value) => value.writeToBuffer(),
      $0.FileMetadata.fromBuffer);
  static final _$createDirectory =
      $grpc.ClientMethod<$0.CreateDirectoryRequest, $0.MutationResponse>(
          '/sexyterminal.filesystem.v1.FileSystem/CreateDirectory',
          ($0.CreateDirectoryRequest value) => value.writeToBuffer(),
          $0.MutationResponse.fromBuffer);
  static final _$copy = $grpc.ClientMethod<$0.CopyRequest, $0.MutationResponse>(
      '/sexyterminal.filesystem.v1.FileSystem/Copy',
      ($0.CopyRequest value) => value.writeToBuffer(),
      $0.MutationResponse.fromBuffer);
  static final _$move = $grpc.ClientMethod<$0.MoveRequest, $0.MutationResponse>(
      '/sexyterminal.filesystem.v1.FileSystem/Move',
      ($0.MoveRequest value) => value.writeToBuffer(),
      $0.MutationResponse.fromBuffer);
  static final _$remove =
      $grpc.ClientMethod<$0.RemoveRequest, $0.MutationResponse>(
          '/sexyterminal.filesystem.v1.FileSystem/Remove',
          ($0.RemoveRequest value) => value.writeToBuffer(),
          $0.MutationResponse.fromBuffer);
  static final _$download =
      $grpc.ClientMethod<$0.DownloadRequest, $0.FileChunk>(
          '/sexyterminal.filesystem.v1.FileSystem/Download',
          ($0.DownloadRequest value) => value.writeToBuffer(),
          $0.FileChunk.fromBuffer);
  static final _$upload =
      $grpc.ClientMethod<$0.UploadRequest, $0.UploadResponse>(
          '/sexyterminal.filesystem.v1.FileSystem/Upload',
          ($0.UploadRequest value) => value.writeToBuffer(),
          $0.UploadResponse.fromBuffer);
}

@$pb.GrpcServiceName('sexyterminal.filesystem.v1.FileSystem')
abstract class FileSystemServiceBase extends $grpc.Service {
  $core.String get $name => 'sexyterminal.filesystem.v1.FileSystem';

  FileSystemServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.LocationsRequest, $0.LocationsResponse>(
        'Locations',
        locations_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.LocationsRequest.fromBuffer(value),
        ($0.LocationsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PathRequest, $0.DirectoryEntry>(
        'ListDirectory',
        listDirectory_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.PathRequest.fromBuffer(value),
        ($0.DirectoryEntry value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PathRequest, $0.FileMetadata>(
        'Stat',
        stat_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.PathRequest.fromBuffer(value),
        ($0.FileMetadata value) => value.writeToBuffer()));
    $addMethod(
        $grpc.ServiceMethod<$0.CreateDirectoryRequest, $0.MutationResponse>(
            'CreateDirectory',
            createDirectory_Pre,
            false,
            false,
            ($core.List<$core.int> value) =>
                $0.CreateDirectoryRequest.fromBuffer(value),
            ($0.MutationResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.CopyRequest, $0.MutationResponse>(
        'Copy',
        copy_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.CopyRequest.fromBuffer(value),
        ($0.MutationResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.MoveRequest, $0.MutationResponse>(
        'Move',
        move_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.MoveRequest.fromBuffer(value),
        ($0.MutationResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RemoveRequest, $0.MutationResponse>(
        'Remove',
        remove_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.RemoveRequest.fromBuffer(value),
        ($0.MutationResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DownloadRequest, $0.FileChunk>(
        'Download',
        download_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.DownloadRequest.fromBuffer(value),
        ($0.FileChunk value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UploadRequest, $0.UploadResponse>(
        'Upload',
        upload,
        true,
        false,
        ($core.List<$core.int> value) => $0.UploadRequest.fromBuffer(value),
        ($0.UploadResponse value) => value.writeToBuffer()));
  }

  $async.Future<$0.LocationsResponse> locations_Pre($grpc.ServiceCall $call,
      $async.Future<$0.LocationsRequest> $request) async {
    return locations($call, await $request);
  }

  $async.Future<$0.LocationsResponse> locations(
      $grpc.ServiceCall call, $0.LocationsRequest request);

  $async.Stream<$0.DirectoryEntry> listDirectory_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PathRequest> $request) async* {
    yield* listDirectory($call, await $request);
  }

  $async.Stream<$0.DirectoryEntry> listDirectory(
      $grpc.ServiceCall call, $0.PathRequest request);

  $async.Future<$0.FileMetadata> stat_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PathRequest> $request) async {
    return stat($call, await $request);
  }

  $async.Future<$0.FileMetadata> stat(
      $grpc.ServiceCall call, $0.PathRequest request);

  $async.Future<$0.MutationResponse> createDirectory_Pre(
      $grpc.ServiceCall $call,
      $async.Future<$0.CreateDirectoryRequest> $request) async {
    return createDirectory($call, await $request);
  }

  $async.Future<$0.MutationResponse> createDirectory(
      $grpc.ServiceCall call, $0.CreateDirectoryRequest request);

  $async.Future<$0.MutationResponse> copy_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.CopyRequest> $request) async {
    return copy($call, await $request);
  }

  $async.Future<$0.MutationResponse> copy(
      $grpc.ServiceCall call, $0.CopyRequest request);

  $async.Future<$0.MutationResponse> move_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.MoveRequest> $request) async {
    return move($call, await $request);
  }

  $async.Future<$0.MutationResponse> move(
      $grpc.ServiceCall call, $0.MoveRequest request);

  $async.Future<$0.MutationResponse> remove_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.RemoveRequest> $request) async {
    return remove($call, await $request);
  }

  $async.Future<$0.MutationResponse> remove(
      $grpc.ServiceCall call, $0.RemoveRequest request);

  $async.Stream<$0.FileChunk> download_Pre($grpc.ServiceCall $call,
      $async.Future<$0.DownloadRequest> $request) async* {
    yield* download($call, await $request);
  }

  $async.Stream<$0.FileChunk> download(
      $grpc.ServiceCall call, $0.DownloadRequest request);

  $async.Future<$0.UploadResponse> upload(
      $grpc.ServiceCall call, $async.Stream<$0.UploadRequest> request);
}
