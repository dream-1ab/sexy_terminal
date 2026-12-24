// This is a generated file - do not edit.
//
// Generated from filesystem.proto.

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

@$core.Deprecated('Use fileKindDescriptor instead')
const FileKind$json = {
  '1': 'FileKind',
  '2': [
    {'1': 'FILE_KIND_UNSPECIFIED', '2': 0},
    {'1': 'FILE_KIND_FILE', '2': 1},
    {'1': 'FILE_KIND_DIRECTORY', '2': 2},
    {'1': 'FILE_KIND_SYMLINK', '2': 3},
    {'1': 'FILE_KIND_OTHER', '2': 4},
  ],
};

/// Descriptor for `FileKind`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List fileKindDescriptor = $convert.base64Decode(
    'CghGaWxlS2luZBIZChVGSUxFX0tJTkRfVU5TUEVDSUZJRUQQABISCg5GSUxFX0tJTkRfRklMRR'
    'ABEhcKE0ZJTEVfS0lORF9ESVJFQ1RPUlkQAhIVChFGSUxFX0tJTkRfU1lNTElOSxADEhMKD0ZJ'
    'TEVfS0lORF9PVEhFUhAE');

@$core.Deprecated('Use locationsRequestDescriptor instead')
const LocationsRequest$json = {
  '1': 'LocationsRequest',
};

/// Descriptor for `LocationsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List locationsRequestDescriptor =
    $convert.base64Decode('ChBMb2NhdGlvbnNSZXF1ZXN0');

@$core.Deprecated('Use locationsResponseDescriptor instead')
const LocationsResponse$json = {
  '1': 'LocationsResponse',
  '2': [
    {'1': 'home', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'home', '17': true},
    {
      '1': 'working_directory',
      '3': 2,
      '4': 1,
      '5': 9,
      '10': 'workingDirectory'
    },
  ],
  '8': [
    {'1': '_home'},
  ],
};

/// Descriptor for `LocationsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List locationsResponseDescriptor = $convert.base64Decode(
    'ChFMb2NhdGlvbnNSZXNwb25zZRIXCgRob21lGAEgASgJSABSBGhvbWWIAQESKwoRd29ya2luZ1'
    '9kaXJlY3RvcnkYAiABKAlSEHdvcmtpbmdEaXJlY3RvcnlCBwoFX2hvbWU=');

@$core.Deprecated('Use pathRequestDescriptor instead')
const PathRequest$json = {
  '1': 'PathRequest',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
  ],
};

/// Descriptor for `PathRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pathRequestDescriptor =
    $convert.base64Decode('CgtQYXRoUmVxdWVzdBISCgRwYXRoGAEgASgJUgRwYXRo');

@$core.Deprecated('Use fileMetadataDescriptor instead')
const FileMetadata$json = {
  '1': 'FileMetadata',
  '2': [
    {
      '1': 'kind',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.filesystem.v1.FileKind',
      '10': 'kind'
    },
    {'1': 'size', '3': 2, '4': 1, '5': 4, '10': 'size'},
    {
      '1': 'modified_unix_ms',
      '3': 3,
      '4': 1,
      '5': 3,
      '9': 0,
      '10': 'modifiedUnixMs',
      '17': true
    },
    {
      '1': 'unix_mode',
      '3': 4,
      '4': 1,
      '5': 13,
      '9': 1,
      '10': 'unixMode',
      '17': true
    },
  ],
  '8': [
    {'1': '_modified_unix_ms'},
    {'1': '_unix_mode'},
  ],
};

/// Descriptor for `FileMetadata`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fileMetadataDescriptor = $convert.base64Decode(
    'CgxGaWxlTWV0YWRhdGESOAoEa2luZBgBIAEoDjIkLnNleHl0ZXJtaW5hbC5maWxlc3lzdGVtLn'
    'YxLkZpbGVLaW5kUgRraW5kEhIKBHNpemUYAiABKARSBHNpemUSLQoQbW9kaWZpZWRfdW5peF9t'
    'cxgDIAEoA0gAUg5tb2RpZmllZFVuaXhNc4gBARIgCgl1bml4X21vZGUYBCABKA1IAVIIdW5peE'
    '1vZGWIAQFCEwoRX21vZGlmaWVkX3VuaXhfbXNCDAoKX3VuaXhfbW9kZQ==');

@$core.Deprecated('Use directoryEntryDescriptor instead')
const DirectoryEntry$json = {
  '1': 'DirectoryEntry',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'metadata',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.filesystem.v1.FileMetadata',
      '10': 'metadata'
    },
  ],
};

/// Descriptor for `DirectoryEntry`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List directoryEntryDescriptor = $convert.base64Decode(
    'Cg5EaXJlY3RvcnlFbnRyeRISCgRuYW1lGAEgASgJUgRuYW1lEkQKCG1ldGFkYXRhGAIgASgLMi'
    'guc2V4eXRlcm1pbmFsLmZpbGVzeXN0ZW0udjEuRmlsZU1ldGFkYXRhUghtZXRhZGF0YQ==');

@$core.Deprecated('Use createDirectoryRequestDescriptor instead')
const CreateDirectoryRequest$json = {
  '1': 'CreateDirectoryRequest',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'parents', '3': 2, '4': 1, '5': 8, '10': 'parents'},
  ],
};

/// Descriptor for `CreateDirectoryRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createDirectoryRequestDescriptor =
    $convert.base64Decode(
        'ChZDcmVhdGVEaXJlY3RvcnlSZXF1ZXN0EhIKBHBhdGgYASABKAlSBHBhdGgSGAoHcGFyZW50cx'
        'gCIAEoCFIHcGFyZW50cw==');

@$core.Deprecated('Use copyRequestDescriptor instead')
const CopyRequest$json = {
  '1': 'CopyRequest',
  '2': [
    {'1': 'source', '3': 1, '4': 1, '5': 9, '10': 'source'},
    {'1': 'destination', '3': 2, '4': 1, '5': 9, '10': 'destination'},
  ],
};

/// Descriptor for `CopyRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List copyRequestDescriptor = $convert.base64Decode(
    'CgtDb3B5UmVxdWVzdBIWCgZzb3VyY2UYASABKAlSBnNvdXJjZRIgCgtkZXN0aW5hdGlvbhgCIA'
    'EoCVILZGVzdGluYXRpb24=');

@$core.Deprecated('Use moveRequestDescriptor instead')
const MoveRequest$json = {
  '1': 'MoveRequest',
  '2': [
    {'1': 'source', '3': 1, '4': 1, '5': 9, '10': 'source'},
    {'1': 'destination', '3': 2, '4': 1, '5': 9, '10': 'destination'},
    {'1': 'no_replace', '3': 3, '4': 1, '5': 8, '10': 'noReplace'},
  ],
};

/// Descriptor for `MoveRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List moveRequestDescriptor = $convert.base64Decode(
    'CgtNb3ZlUmVxdWVzdBIWCgZzb3VyY2UYASABKAlSBnNvdXJjZRIgCgtkZXN0aW5hdGlvbhgCIA'
    'EoCVILZGVzdGluYXRpb24SHQoKbm9fcmVwbGFjZRgDIAEoCFIJbm9SZXBsYWNl');

@$core.Deprecated('Use removeRequestDescriptor instead')
const RemoveRequest$json = {
  '1': 'RemoveRequest',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'recursive', '3': 2, '4': 1, '5': 8, '10': 'recursive'},
  ],
};

/// Descriptor for `RemoveRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List removeRequestDescriptor = $convert.base64Decode(
    'Cg1SZW1vdmVSZXF1ZXN0EhIKBHBhdGgYASABKAlSBHBhdGgSHAoJcmVjdXJzaXZlGAIgASgIUg'
    'lyZWN1cnNpdmU=');

@$core.Deprecated('Use mutationResponseDescriptor instead')
const MutationResponse$json = {
  '1': 'MutationResponse',
};

/// Descriptor for `MutationResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mutationResponseDescriptor =
    $convert.base64Decode('ChBNdXRhdGlvblJlc3BvbnNl');

@$core.Deprecated('Use downloadRequestDescriptor instead')
const DownloadRequest$json = {
  '1': 'DownloadRequest',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'offset', '3': 2, '4': 1, '5': 4, '10': 'offset'},
    {'1': 'length', '3': 3, '4': 1, '5': 4, '9': 0, '10': 'length', '17': true},
  ],
  '8': [
    {'1': '_length'},
  ],
};

/// Descriptor for `DownloadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List downloadRequestDescriptor = $convert.base64Decode(
    'Cg9Eb3dubG9hZFJlcXVlc3QSEgoEcGF0aBgBIAEoCVIEcGF0aBIWCgZvZmZzZXQYAiABKARSBm'
    '9mZnNldBIbCgZsZW5ndGgYAyABKARIAFIGbGVuZ3RoiAEBQgkKB19sZW5ndGg=');

@$core.Deprecated('Use fileChunkDescriptor instead')
const FileChunk$json = {
  '1': 'FileChunk',
  '2': [
    {'1': 'data', '3': 1, '4': 1, '5': 12, '10': 'data'},
    {
      '1': 'sha256',
      '3': 2,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'sha256',
      '17': true
    },
  ],
  '8': [
    {'1': '_sha256'},
  ],
};

/// Descriptor for `FileChunk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fileChunkDescriptor = $convert.base64Decode(
    'CglGaWxlQ2h1bmsSEgoEZGF0YRgBIAEoDFIEZGF0YRIbCgZzaGEyNTYYAiABKAxIAFIGc2hhMj'
    'U2iAEBQgkKB19zaGEyNTY=');

@$core.Deprecated('Use uploadHeaderDescriptor instead')
const UploadHeader$json = {
  '1': 'UploadHeader',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'overwrite', '3': 2, '4': 1, '5': 8, '10': 'overwrite'},
    {'1': 'size', '3': 3, '4': 1, '5': 4, '9': 0, '10': 'size', '17': true},
    {
      '1': 'sha256',
      '3': 4,
      '4': 1,
      '5': 12,
      '9': 1,
      '10': 'sha256',
      '17': true
    },
  ],
  '8': [
    {'1': '_size'},
    {'1': '_sha256'},
  ],
};

/// Descriptor for `UploadHeader`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadHeaderDescriptor = $convert.base64Decode(
    'CgxVcGxvYWRIZWFkZXISEgoEcGF0aBgBIAEoCVIEcGF0aBIcCglvdmVyd3JpdGUYAiABKAhSCW'
    '92ZXJ3cml0ZRIXCgRzaXplGAMgASgESABSBHNpemWIAQESGwoGc2hhMjU2GAQgASgMSAFSBnNo'
    'YTI1NogBAUIHCgVfc2l6ZUIJCgdfc2hhMjU2');

@$core.Deprecated('Use uploadRequestDescriptor instead')
const UploadRequest$json = {
  '1': 'UploadRequest',
  '2': [
    {
      '1': 'header',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.filesystem.v1.UploadHeader',
      '9': 0,
      '10': 'header'
    },
    {'1': 'data', '3': 2, '4': 1, '5': 12, '9': 0, '10': 'data'},
  ],
  '8': [
    {'1': 'part'},
  ],
};

/// Descriptor for `UploadRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadRequestDescriptor = $convert.base64Decode(
    'Cg1VcGxvYWRSZXF1ZXN0EkIKBmhlYWRlchgBIAEoCzIoLnNleHl0ZXJtaW5hbC5maWxlc3lzdG'
    'VtLnYxLlVwbG9hZEhlYWRlckgAUgZoZWFkZXISFAoEZGF0YRgCIAEoDEgAUgRkYXRhQgYKBHBh'
    'cnQ=');

@$core.Deprecated('Use uploadResponseDescriptor instead')
const UploadResponse$json = {
  '1': 'UploadResponse',
  '2': [
    {'1': 'bytes_written', '3': 1, '4': 1, '5': 4, '10': 'bytesWritten'},
  ],
};

/// Descriptor for `UploadResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List uploadResponseDescriptor = $convert.base64Decode(
    'Cg5VcGxvYWRSZXNwb25zZRIjCg1ieXRlc193cml0dGVuGAEgASgEUgxieXRlc1dyaXR0ZW4=');
