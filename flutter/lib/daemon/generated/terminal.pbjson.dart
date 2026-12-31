// This is a generated file - do not edit.
//
// Generated from terminal.proto.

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

@$core.Deprecated('Use mouseModeDescriptor instead')
const MouseMode$json = {
  '1': 'MouseMode',
  '2': [
    {'1': 'MOUSE_OFF', '2': 0},
    {'1': 'MOUSE_PRESS', '2': 1},
    {'1': 'MOUSE_PRESS_RELEASE', '2': 2},
    {'1': 'MOUSE_DRAG', '2': 3},
    {'1': 'MOUSE_ANY_MOTION', '2': 4},
  ],
};

/// Descriptor for `MouseMode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List mouseModeDescriptor = $convert.base64Decode(
    'CglNb3VzZU1vZGUSDQoJTU9VU0VfT0ZGEAASDwoLTU9VU0VfUFJFU1MQARIXChNNT1VTRV9QUk'
    'VTU19SRUxFQVNFEAISDgoKTU9VU0VfRFJBRxADEhQKEE1PVVNFX0FOWV9NT1RJT04QBA==');

@$core.Deprecated('Use mouseEncodingDescriptor instead')
const MouseEncoding$json = {
  '1': 'MouseEncoding',
  '2': [
    {'1': 'MOUSE_LEGACY', '2': 0},
    {'1': 'MOUSE_UTF8', '2': 1},
    {'1': 'MOUSE_SGR', '2': 2},
  ],
};

/// Descriptor for `MouseEncoding`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List mouseEncodingDescriptor = $convert.base64Decode(
    'Cg1Nb3VzZUVuY29kaW5nEhAKDE1PVVNFX0xFR0FDWRAAEg4KCk1PVVNFX1VURjgQARINCglNT1'
    'VTRV9TR1IQAg==');

@$core.Deprecated('Use emptyDescriptor instead')
const Empty$json = {
  '1': 'Empty',
};

/// Descriptor for `Empty`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List emptyDescriptor =
    $convert.base64Decode('CgVFbXB0eQ==');

@$core.Deprecated('Use daemonInstallRequestDescriptor instead')
const DaemonInstallRequest$json = {
  '1': 'DaemonInstallRequest',
  '2': [
    {
      '1': 'executable',
      '3': 1,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'executable',
      '17': true
    },
  ],
  '8': [
    {'1': '_executable'},
  ],
};

/// Descriptor for `DaemonInstallRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List daemonInstallRequestDescriptor = $convert.base64Decode(
    'ChREYWVtb25JbnN0YWxsUmVxdWVzdBIjCgpleGVjdXRhYmxlGAEgASgJSABSCmV4ZWN1dGFibG'
    'WIAQFCDQoLX2V4ZWN1dGFibGU=');

@$core.Deprecated('Use daemonLifecycleStatusDescriptor instead')
const DaemonLifecycleStatus$json = {
  '1': 'DaemonLifecycleStatus',
  '2': [
    {'1': 'installed', '3': 1, '4': 1, '5': 8, '10': 'installed'},
    {
      '1': 'installed_executable',
      '3': 2,
      '4': 1,
      '5': 9,
      '10': 'installedExecutable'
    },
    {
      '1': 'installed_version',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'installedVersion'
    },
    {
      '1': 'startup_registered',
      '3': 4,
      '4': 1,
      '5': 8,
      '10': 'startupRegistered'
    },
    {
      '1': 'startup_mechanism',
      '3': 5,
      '4': 1,
      '5': 9,
      '10': 'startupMechanism'
    },
    {'1': 'running', '3': 6, '4': 1, '5': 8, '10': 'running'},
    {
      '1': 'running_executable',
      '3': 7,
      '4': 1,
      '5': 9,
      '10': 'runningExecutable'
    },
    {'1': 'running_version', '3': 8, '4': 1, '5': 9, '10': 'runningVersion'},
    {'1': 'workspace_config', '3': 9, '4': 1, '5': 9, '10': 'workspaceConfig'},
    {'1': 'log_path', '3': 10, '4': 1, '5': 9, '10': 'logPath'},
    {
      '1': 'host_operating_system',
      '3': 11,
      '4': 1,
      '5': 9,
      '10': 'hostOperatingSystem'
    },
    {
      '1': 'host_architecture',
      '3': 12,
      '4': 1,
      '5': 9,
      '10': 'hostArchitecture'
    },
  ],
};

/// Descriptor for `DaemonLifecycleStatus`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List daemonLifecycleStatusDescriptor = $convert.base64Decode(
    'ChVEYWVtb25MaWZlY3ljbGVTdGF0dXMSHAoJaW5zdGFsbGVkGAEgASgIUglpbnN0YWxsZWQSMQ'
    'oUaW5zdGFsbGVkX2V4ZWN1dGFibGUYAiABKAlSE2luc3RhbGxlZEV4ZWN1dGFibGUSKwoRaW5z'
    'dGFsbGVkX3ZlcnNpb24YAyABKAlSEGluc3RhbGxlZFZlcnNpb24SLQoSc3RhcnR1cF9yZWdpc3'
    'RlcmVkGAQgASgIUhFzdGFydHVwUmVnaXN0ZXJlZBIrChFzdGFydHVwX21lY2hhbmlzbRgFIAEo'
    'CVIQc3RhcnR1cE1lY2hhbmlzbRIYCgdydW5uaW5nGAYgASgIUgdydW5uaW5nEi0KEnJ1bm5pbm'
    'dfZXhlY3V0YWJsZRgHIAEoCVIRcnVubmluZ0V4ZWN1dGFibGUSJwoPcnVubmluZ192ZXJzaW9u'
    'GAggASgJUg5ydW5uaW5nVmVyc2lvbhIpChB3b3Jrc3BhY2VfY29uZmlnGAkgASgJUg93b3Jrc3'
    'BhY2VDb25maWcSGQoIbG9nX3BhdGgYCiABKAlSB2xvZ1BhdGgSMgoVaG9zdF9vcGVyYXRpbmdf'
    'c3lzdGVtGAsgASgJUhNob3N0T3BlcmF0aW5nU3lzdGVtEisKEWhvc3RfYXJjaGl0ZWN0dXJlGA'
    'wgASgJUhBob3N0QXJjaGl0ZWN0dXJl');

@$core.Deprecated('Use daemonStatusDescriptor instead')
const DaemonStatus$json = {
  '1': 'DaemonStatus',
  '2': [
    {
      '1': 'profiles',
      '3': 1,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'profiles',
      '17': true
    },
    {'1': 'version', '3': 2, '4': 1, '5': 9, '10': 'version'},
    {
      '1': 'executable',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'executable',
      '17': true
    },
    {
      '1': 'hostname',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'hostname',
      '17': true
    },
    {
      '1': 'operating_system',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 3,
      '10': 'operatingSystem',
      '17': true
    },
    {
      '1': 'architecture',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 4,
      '10': 'architecture',
      '17': true
    },
    {
      '1': 'kernel_version',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 5,
      '10': 'kernelVersion',
      '17': true
    },
    {
      '1': 'working_directory',
      '3': 8,
      '4': 1,
      '5': 9,
      '9': 6,
      '10': 'workingDirectory',
      '17': true
    },
  ],
  '8': [
    {'1': '_profiles'},
    {'1': '_executable'},
    {'1': '_hostname'},
    {'1': '_operating_system'},
    {'1': '_architecture'},
    {'1': '_kernel_version'},
    {'1': '_working_directory'},
  ],
};

/// Descriptor for `DaemonStatus`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List daemonStatusDescriptor = $convert.base64Decode(
    'CgxEYWVtb25TdGF0dXMSHwoIcHJvZmlsZXMYASABKAlIAFIIcHJvZmlsZXOIAQESGAoHdmVyc2'
    'lvbhgCIAEoCVIHdmVyc2lvbhIjCgpleGVjdXRhYmxlGAMgASgJSAFSCmV4ZWN1dGFibGWIAQES'
    'HwoIaG9zdG5hbWUYBCABKAlIAlIIaG9zdG5hbWWIAQESLgoQb3BlcmF0aW5nX3N5c3RlbRgFIA'
    'EoCUgDUg9vcGVyYXRpbmdTeXN0ZW2IAQESJwoMYXJjaGl0ZWN0dXJlGAYgASgJSARSDGFyY2hp'
    'dGVjdHVyZYgBARIqCg5rZXJuZWxfdmVyc2lvbhgHIAEoCUgFUg1rZXJuZWxWZXJzaW9uiAEBEj'
    'AKEXdvcmtpbmdfZGlyZWN0b3J5GAggASgJSAZSEHdvcmtpbmdEaXJlY3RvcnmIAQFCCwoJX3By'
    'b2ZpbGVzQg0KC19leGVjdXRhYmxlQgsKCV9ob3N0bmFtZUITChFfb3BlcmF0aW5nX3N5c3RlbU'
    'IPCg1fYXJjaGl0ZWN0dXJlQhEKD19rZXJuZWxfdmVyc2lvbkIUChJfd29ya2luZ19kaXJlY3Rv'
    'cnk=');

@$core.Deprecated('Use sessionRefDescriptor instead')
const SessionRef$json = {
  '1': 'SessionRef',
  '2': [
    {'1': 'workspace', '3': 1, '4': 1, '5': 9, '10': 'workspace'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `SessionRef`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sessionRefDescriptor = $convert.base64Decode(
    'CgpTZXNzaW9uUmVmEhwKCXdvcmtzcGFjZRgBIAEoCVIJd29ya3NwYWNlEhIKBG5hbWUYAiABKA'
    'lSBG5hbWU=');

@$core.Deprecated('Use renameSessionRequestDescriptor instead')
const RenameSessionRequest$json = {
  '1': 'RenameSessionRequest',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.SessionRef',
      '10': 'session'
    },
    {'1': 'new_name', '3': 2, '4': 1, '5': 9, '10': 'newName'},
  ],
};

/// Descriptor for `RenameSessionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List renameSessionRequestDescriptor = $convert.base64Decode(
    'ChRSZW5hbWVTZXNzaW9uUmVxdWVzdBI1CgdzZXNzaW9uGAEgASgLMhsuc2V4eXRlcm1pbmFsLn'
    'YxLlNlc3Npb25SZWZSB3Nlc3Npb24SGQoIbmV3X25hbWUYAiABKAlSB25ld05hbWU=');

@$core.Deprecated('Use profileMetadataDescriptor instead')
const ProfileMetadata$json = {
  '1': 'ProfileMetadata',
  '2': [
    {'1': 'json', '3': 1, '4': 1, '5': 9, '10': 'json'},
  ],
};

/// Descriptor for `ProfileMetadata`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List profileMetadataDescriptor = $convert
    .base64Decode('Cg9Qcm9maWxlTWV0YWRhdGESEgoEanNvbhgBIAEoCVIEanNvbg==');

@$core.Deprecated('Use updateWorkspaceMetadataRequestDescriptor instead')
const UpdateWorkspaceMetadataRequest$json = {
  '1': 'UpdateWorkspaceMetadataRequest',
  '2': [
    {
      '1': 'workspace',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.WorkspaceRef',
      '10': 'workspace'
    },
    {
      '1': 'metadata',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.ProfileMetadata',
      '10': 'metadata'
    },
  ],
};

/// Descriptor for `UpdateWorkspaceMetadataRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateWorkspaceMetadataRequestDescriptor =
    $convert.base64Decode(
        'Ch5VcGRhdGVXb3Jrc3BhY2VNZXRhZGF0YVJlcXVlc3QSOwoJd29ya3NwYWNlGAEgASgLMh0uc2'
        'V4eXRlcm1pbmFsLnYxLldvcmtzcGFjZVJlZlIJd29ya3NwYWNlEjwKCG1ldGFkYXRhGAIgASgL'
        'MiAuc2V4eXRlcm1pbmFsLnYxLlByb2ZpbGVNZXRhZGF0YVIIbWV0YWRhdGE=');

@$core.Deprecated('Use updateSessionMetadataRequestDescriptor instead')
const UpdateSessionMetadataRequest$json = {
  '1': 'UpdateSessionMetadataRequest',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.SessionRef',
      '10': 'session'
    },
    {
      '1': 'metadata',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.ProfileMetadata',
      '10': 'metadata'
    },
  ],
};

/// Descriptor for `UpdateSessionMetadataRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List updateSessionMetadataRequestDescriptor =
    $convert.base64Decode(
        'ChxVcGRhdGVTZXNzaW9uTWV0YWRhdGFSZXF1ZXN0EjUKB3Nlc3Npb24YASABKAsyGy5zZXh5dG'
        'VybWluYWwudjEuU2Vzc2lvblJlZlIHc2Vzc2lvbhI8CghtZXRhZGF0YRgCIAEoCzIgLnNleHl0'
        'ZXJtaW5hbC52MS5Qcm9maWxlTWV0YWRhdGFSCG1ldGFkYXRh');

@$core.Deprecated('Use sessionInfoDescriptor instead')
const SessionInfo$json = {
  '1': 'SessionInfo',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.SessionRef',
      '10': 'session'
    },
    {'1': 'id', '3': 2, '4': 1, '5': 9, '10': 'id'},
    {'1': 'running', '3': 3, '4': 1, '5': 8, '10': 'running'},
    {
      '1': 'metadata',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.ProfileMetadata',
      '10': 'metadata'
    },
  ],
};

/// Descriptor for `SessionInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sessionInfoDescriptor = $convert.base64Decode(
    'CgtTZXNzaW9uSW5mbxI1CgdzZXNzaW9uGAEgASgLMhsuc2V4eXRlcm1pbmFsLnYxLlNlc3Npb2'
    '5SZWZSB3Nlc3Npb24SDgoCaWQYAiABKAlSAmlkEhgKB3J1bm5pbmcYAyABKAhSB3J1bm5pbmcS'
    'PAoIbWV0YWRhdGEYBCABKAsyIC5zZXh5dGVybWluYWwudjEuUHJvZmlsZU1ldGFkYXRhUghtZX'
    'RhZGF0YQ==');

@$core.Deprecated('Use sessionListDescriptor instead')
const SessionList$json = {
  '1': 'SessionList',
  '2': [
    {
      '1': 'sessions',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.v1.SessionInfo',
      '10': 'sessions'
    },
    {'1': 'workspaces', '3': 2, '4': 3, '5': 9, '10': 'workspaces'},
    {
      '1': 'workspace_metadata',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.v1.SessionList.WorkspaceMetadataEntry',
      '10': 'workspaceMetadata'
    },
  ],
  '3': [SessionList_WorkspaceMetadataEntry$json],
};

@$core.Deprecated('Use sessionListDescriptor instead')
const SessionList_WorkspaceMetadataEntry$json = {
  '1': 'WorkspaceMetadataEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {
      '1': 'value',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.ProfileMetadata',
      '10': 'value'
    },
  ],
  '7': {'7': true},
};

/// Descriptor for `SessionList`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sessionListDescriptor = $convert.base64Decode(
    'CgtTZXNzaW9uTGlzdBI4CghzZXNzaW9ucxgBIAMoCzIcLnNleHl0ZXJtaW5hbC52MS5TZXNzaW'
    '9uSW5mb1IIc2Vzc2lvbnMSHgoKd29ya3NwYWNlcxgCIAMoCVIKd29ya3NwYWNlcxJiChJ3b3Jr'
    'c3BhY2VfbWV0YWRhdGEYAyADKAsyMy5zZXh5dGVybWluYWwudjEuU2Vzc2lvbkxpc3QuV29ya3'
    'NwYWNlTWV0YWRhdGFFbnRyeVIRd29ya3NwYWNlTWV0YWRhdGEaZgoWV29ya3NwYWNlTWV0YWRh'
    'dGFFbnRyeRIQCgNrZXkYASABKAlSA2tleRI2CgV2YWx1ZRgCIAEoCzIgLnNleHl0ZXJtaW5hbC'
    '52MS5Qcm9maWxlTWV0YWRhdGFSBXZhbHVlOgI4AQ==');

@$core.Deprecated('Use createSessionDescriptor instead')
const CreateSession$json = {
  '1': 'CreateSession',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.SessionRef',
      '10': 'session'
    },
    {
      '1': 'program',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'program',
      '17': true
    },
    {'1': 'args', '3': 3, '4': 3, '5': 9, '10': 'args'},
  ],
  '8': [
    {'1': '_program'},
  ],
};

/// Descriptor for `CreateSession`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createSessionDescriptor = $convert.base64Decode(
    'Cg1DcmVhdGVTZXNzaW9uEjUKB3Nlc3Npb24YASABKAsyGy5zZXh5dGVybWluYWwudjEuU2Vzc2'
    'lvblJlZlIHc2Vzc2lvbhIdCgdwcm9ncmFtGAIgASgJSABSB3Byb2dyYW2IAQESEgoEYXJncxgD'
    'IAMoCVIEYXJnc0IKCghfcHJvZ3JhbQ==');

@$core.Deprecated('Use attachRequestDescriptor instead')
const AttachRequest$json = {
  '1': 'AttachRequest',
  '2': [
    {'1': 'full_buffers', '3': 6, '4': 1, '5': 8, '10': 'fullBuffers'},
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.SessionRef',
      '9': 0,
      '10': 'session'
    },
    {'1': 'text', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'text'},
    {
      '1': 'protocol_bytes',
      '3': 3,
      '4': 1,
      '5': 12,
      '9': 0,
      '10': 'protocolBytes'
    },
    {
      '1': 'resize',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Size',
      '9': 0,
      '10': 'resize'
    },
    {
      '1': 'key',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Key',
      '9': 0,
      '10': 'key'
    },
  ],
  '8': [
    {'1': 'request'},
  ],
};

/// Descriptor for `AttachRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List attachRequestDescriptor = $convert.base64Decode(
    'Cg1BdHRhY2hSZXF1ZXN0EiEKDGZ1bGxfYnVmZmVycxgGIAEoCFILZnVsbEJ1ZmZlcnMSNwoHc2'
    'Vzc2lvbhgBIAEoCzIbLnNleHl0ZXJtaW5hbC52MS5TZXNzaW9uUmVmSABSB3Nlc3Npb24SFAoE'
    'dGV4dBgCIAEoCUgAUgR0ZXh0EicKDnByb3RvY29sX2J5dGVzGAMgASgMSABSDXByb3RvY29sQn'
    'l0ZXMSLwoGcmVzaXplGAQgASgLMhUuc2V4eXRlcm1pbmFsLnYxLlNpemVIAFIGcmVzaXplEigK'
    'A2tleRgFIAEoCzIULnNleHl0ZXJtaW5hbC52MS5LZXlIAFIDa2V5QgkKB3JlcXVlc3Q=');

@$core.Deprecated('Use keyDescriptor instead')
const Key$json = {
  '1': 'Key',
  '2': [
    {
      '1': 'kind',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.v1.Key.Kind',
      '10': 'kind'
    },
    {'1': 'character', '3': 2, '4': 1, '5': 9, '10': 'character'},
    {'1': 'shift', '3': 3, '4': 1, '5': 8, '10': 'shift'},
    {'1': 'alt', '3': 4, '4': 1, '5': 8, '10': 'alt'},
    {'1': 'ctrl', '3': 5, '4': 1, '5': 8, '10': 'ctrl'},
  ],
  '4': [Key_Kind$json],
};

@$core.Deprecated('Use keyDescriptor instead')
const Key_Kind$json = {
  '1': 'Kind',
  '2': [
    {'1': 'CHARACTER', '2': 0},
    {'1': 'UP', '2': 1},
    {'1': 'DOWN', '2': 2},
    {'1': 'LEFT', '2': 3},
    {'1': 'RIGHT', '2': 4},
    {'1': 'ENTER', '2': 5},
    {'1': 'BACKSPACE', '2': 6},
    {'1': 'TAB', '2': 7},
    {'1': 'ESCAPE', '2': 8},
  ],
};

/// Descriptor for `Key`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List keyDescriptor = $convert.base64Decode(
    'CgNLZXkSLQoEa2luZBgBIAEoDjIZLnNleHl0ZXJtaW5hbC52MS5LZXkuS2luZFIEa2luZBIcCg'
    'ljaGFyYWN0ZXIYAiABKAlSCWNoYXJhY3RlchIUCgVzaGlmdBgDIAEoCFIFc2hpZnQSEAoDYWx0'
    'GAQgASgIUgNhbHQSEgoEY3RybBgFIAEoCFIEY3RybCJrCgRLaW5kEg0KCUNIQVJBQ1RFUhAAEg'
    'YKAlVQEAESCAoERE9XThACEggKBExFRlQQAxIJCgVSSUdIVBAEEgkKBUVOVEVSEAUSDQoJQkFD'
    'S1NQQUNFEAYSBwoDVEFCEAcSCgoGRVNDQVBFEAg=');

@$core.Deprecated('Use sizeDescriptor instead')
const Size$json = {
  '1': 'Size',
  '2': [
    {'1': 'cols', '3': 1, '4': 1, '5': 13, '10': 'cols'},
    {'1': 'rows', '3': 2, '4': 1, '5': 13, '10': 'rows'},
  ],
};

/// Descriptor for `Size`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sizeDescriptor = $convert.base64Decode(
    'CgRTaXplEhIKBGNvbHMYASABKA1SBGNvbHMSEgoEcm93cxgCIAEoDVIEcm93cw==');

@$core.Deprecated('Use colorDescriptor instead')
const Color$json = {
  '1': 'Color',
  '2': [
    {'1': 'indexed', '3': 1, '4': 1, '5': 13, '9': 0, '10': 'indexed'},
    {'1': 'rgb', '3': 2, '4': 1, '5': 13, '9': 0, '10': 'rgb'},
  ],
  '8': [
    {'1': 'value'},
  ],
};

/// Descriptor for `Color`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List colorDescriptor = $convert.base64Decode(
    'CgVDb2xvchIaCgdpbmRleGVkGAEgASgNSABSB2luZGV4ZWQSEgoDcmdiGAIgASgNSABSA3JnYk'
    'IHCgV2YWx1ZQ==');

@$core.Deprecated('Use cellDescriptor instead')
const Cell$json = {
  '1': 'Cell',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
    {
      '1': 'foreground',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Color',
      '10': 'foreground'
    },
    {
      '1': 'background',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Color',
      '10': 'background'
    },
    {'1': 'bold', '3': 4, '4': 1, '5': 8, '10': 'bold'},
    {'1': 'italic', '3': 5, '4': 1, '5': 8, '10': 'italic'},
    {'1': 'underline', '3': 6, '4': 1, '5': 8, '10': 'underline'},
    {'1': 'inverse', '3': 7, '4': 1, '5': 8, '10': 'inverse'},
    {'1': 'wide', '3': 8, '4': 1, '5': 8, '10': 'wide'},
    {'1': 'continuation', '3': 9, '4': 1, '5': 8, '10': 'continuation'},
  ],
};

/// Descriptor for `Cell`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cellDescriptor = $convert.base64Decode(
    'CgRDZWxsEhIKBHRleHQYASABKAlSBHRleHQSNgoKZm9yZWdyb3VuZBgCIAEoCzIWLnNleHl0ZX'
    'JtaW5hbC52MS5Db2xvclIKZm9yZWdyb3VuZBI2CgpiYWNrZ3JvdW5kGAMgASgLMhYuc2V4eXRl'
    'cm1pbmFsLnYxLkNvbG9yUgpiYWNrZ3JvdW5kEhIKBGJvbGQYBCABKAhSBGJvbGQSFgoGaXRhbG'
    'ljGAUgASgIUgZpdGFsaWMSHAoJdW5kZXJsaW5lGAYgASgIUgl1bmRlcmxpbmUSGAoHaW52ZXJz'
    'ZRgHIAEoCFIHaW52ZXJzZRISCgR3aWRlGAggASgIUgR3aWRlEiIKDGNvbnRpbnVhdGlvbhgJIA'
    'EoCFIMY29udGludWF0aW9u');

@$core.Deprecated('Use rowDescriptor instead')
const Row$json = {
  '1': 'Row',
  '2': [
    {'1': 'index', '3': 1, '4': 1, '5': 13, '10': 'index'},
    {
      '1': 'cells',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.v1.Cell',
      '10': 'cells'
    },
  ],
};

/// Descriptor for `Row`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List rowDescriptor = $convert.base64Decode(
    'CgNSb3cSFAoFaW5kZXgYASABKA1SBWluZGV4EisKBWNlbGxzGAIgAygLMhUuc2V4eXRlcm1pbm'
    'FsLnYxLkNlbGxSBWNlbGxz');

@$core.Deprecated('Use cursorDescriptor instead')
const Cursor$json = {
  '1': 'Cursor',
  '2': [
    {'1': 'row', '3': 1, '4': 1, '5': 13, '10': 'row'},
    {'1': 'col', '3': 2, '4': 1, '5': 13, '10': 'col'},
    {'1': 'hidden', '3': 3, '4': 1, '5': 8, '10': 'hidden'},
  ],
};

/// Descriptor for `Cursor`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cursorDescriptor = $convert.base64Decode(
    'CgZDdXJzb3ISEAoDcm93GAEgASgNUgNyb3cSEAoDY29sGAIgASgNUgNjb2wSFgoGaGlkZGVuGA'
    'MgASgIUgZoaWRkZW4=');

@$core.Deprecated('Use screenUpdateDescriptor instead')
const ScreenUpdate$json = {
  '1': 'ScreenUpdate',
  '2': [
    {'1': 'generation', '3': 1, '4': 1, '5': 4, '10': 'generation'},
    {'1': 'revision', '3': 2, '4': 1, '5': 4, '10': 'revision'},
    {
      '1': 'base_revision',
      '3': 3,
      '4': 1,
      '5': 4,
      '9': 0,
      '10': 'baseRevision',
      '17': true
    },
    {
      '1': 'size',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Size',
      '10': 'size'
    },
    {
      '1': 'rows',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.v1.Row',
      '10': 'rows'
    },
    {
      '1': 'cursor',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Cursor',
      '10': 'cursor'
    },
    {'1': 'alternate_screen', '3': 7, '4': 1, '5': 8, '10': 'alternateScreen'},
    {
      '1': 'buffer_chunk',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.BufferChunk',
      '10': 'bufferChunk'
    },
    {
      '1': 'retained_history_rows',
      '3': 9,
      '4': 1,
      '5': 13,
      '9': 1,
      '10': 'retainedHistoryRows',
      '17': true
    },
    {'1': 'history_drop', '3': 10, '4': 1, '5': 13, '10': 'historyDrop'},
    {
      '1': 'primary_cursor',
      '3': 11,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Cursor',
      '10': 'primaryCursor'
    },
    {
      '1': 'alternate_cursor',
      '3': 12,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.Cursor',
      '10': 'alternateCursor'
    },
    {
      '1': 'mouse_mode',
      '3': 13,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.v1.MouseMode',
      '10': 'mouseMode'
    },
    {
      '1': 'mouse_encoding',
      '3': 14,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.v1.MouseEncoding',
      '10': 'mouseEncoding'
    },
  ],
  '8': [
    {'1': '_base_revision'},
    {'1': '_retained_history_rows'},
  ],
};

/// Descriptor for `ScreenUpdate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List screenUpdateDescriptor = $convert.base64Decode(
    'CgxTY3JlZW5VcGRhdGUSHgoKZ2VuZXJhdGlvbhgBIAEoBFIKZ2VuZXJhdGlvbhIaCghyZXZpc2'
    'lvbhgCIAEoBFIIcmV2aXNpb24SKAoNYmFzZV9yZXZpc2lvbhgDIAEoBEgAUgxiYXNlUmV2aXNp'
    'b26IAQESKQoEc2l6ZRgEIAEoCzIVLnNleHl0ZXJtaW5hbC52MS5TaXplUgRzaXplEigKBHJvd3'
    'MYBSADKAsyFC5zZXh5dGVybWluYWwudjEuUm93UgRyb3dzEi8KBmN1cnNvchgGIAEoCzIXLnNl'
    'eHl0ZXJtaW5hbC52MS5DdXJzb3JSBmN1cnNvchIpChBhbHRlcm5hdGVfc2NyZWVuGAcgASgIUg'
    '9hbHRlcm5hdGVTY3JlZW4SPwoMYnVmZmVyX2NodW5rGAggASgLMhwuc2V4eXRlcm1pbmFsLnYx'
    'LkJ1ZmZlckNodW5rUgtidWZmZXJDaHVuaxI3ChVyZXRhaW5lZF9oaXN0b3J5X3Jvd3MYCSABKA'
    '1IAVITcmV0YWluZWRIaXN0b3J5Um93c4gBARIhCgxoaXN0b3J5X2Ryb3AYCiABKA1SC2hpc3Rv'
    'cnlEcm9wEj4KDnByaW1hcnlfY3Vyc29yGAsgASgLMhcuc2V4eXRlcm1pbmFsLnYxLkN1cnNvcl'
    'INcHJpbWFyeUN1cnNvchJCChBhbHRlcm5hdGVfY3Vyc29yGAwgASgLMhcuc2V4eXRlcm1pbmFs'
    'LnYxLkN1cnNvclIPYWx0ZXJuYXRlQ3Vyc29yEjkKCm1vdXNlX21vZGUYDSABKA4yGi5zZXh5dG'
    'VybWluYWwudjEuTW91c2VNb2RlUgltb3VzZU1vZGUSRQoObW91c2VfZW5jb2RpbmcYDiABKA4y'
    'Hi5zZXh5dGVybWluYWwudjEuTW91c2VFbmNvZGluZ1INbW91c2VFbmNvZGluZ0IQCg5fYmFzZV'
    '9yZXZpc2lvbkIYChZfcmV0YWluZWRfaGlzdG9yeV9yb3dz');

@$core.Deprecated('Use sessionSettingsDescriptor instead')
const SessionSettings$json = {
  '1': 'SessionSettings',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.SessionRef',
      '10': 'session'
    },
    {
      '1': 'program',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'program',
      '17': true
    },
    {'1': 'args', '3': 3, '4': 3, '5': 9, '10': 'args'},
    {
      '1': 'working_directory',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'workingDirectory',
      '17': true
    },
    {
      '1': 'environment',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.v1.SessionSettings.EnvironmentEntry',
      '10': 'environment'
    },
    {'1': 'startup_input', '3': 6, '4': 3, '5': 9, '10': 'startupInput'},
    {'1': 'auto_start', '3': 7, '4': 1, '5': 8, '10': 'autoStart'},
    {
      '1': 'restart',
      '3': 8,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.v1.SessionSettings.Restart',
      '10': 'restart'
    },
    {'1': 'delay_ms', '3': 9, '4': 1, '5': 4, '10': 'delayMs'},
  ],
  '3': [SessionSettings_EnvironmentEntry$json],
  '4': [SessionSettings_Restart$json],
  '8': [
    {'1': '_program'},
    {'1': '_working_directory'},
  ],
};

@$core.Deprecated('Use sessionSettingsDescriptor instead')
const SessionSettings_EnvironmentEntry$json = {
  '1': 'EnvironmentEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

@$core.Deprecated('Use sessionSettingsDescriptor instead')
const SessionSettings_Restart$json = {
  '1': 'Restart',
  '2': [
    {'1': 'NEVER', '2': 0},
    {'1': 'ON_FAILURE', '2': 1},
    {'1': 'ALWAYS', '2': 2},
  ],
};

/// Descriptor for `SessionSettings`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sessionSettingsDescriptor = $convert.base64Decode(
    'Cg9TZXNzaW9uU2V0dGluZ3MSNQoHc2Vzc2lvbhgBIAEoCzIbLnNleHl0ZXJtaW5hbC52MS5TZX'
    'NzaW9uUmVmUgdzZXNzaW9uEh0KB3Byb2dyYW0YAiABKAlIAFIHcHJvZ3JhbYgBARISCgRhcmdz'
    'GAMgAygJUgRhcmdzEjAKEXdvcmtpbmdfZGlyZWN0b3J5GAQgASgJSAFSEHdvcmtpbmdEaXJlY3'
    'RvcnmIAQESUwoLZW52aXJvbm1lbnQYBSADKAsyMS5zZXh5dGVybWluYWwudjEuU2Vzc2lvblNl'
    'dHRpbmdzLkVudmlyb25tZW50RW50cnlSC2Vudmlyb25tZW50EiMKDXN0YXJ0dXBfaW5wdXQYBi'
    'ADKAlSDHN0YXJ0dXBJbnB1dBIdCgphdXRvX3N0YXJ0GAcgASgIUglhdXRvU3RhcnQSQgoHcmVz'
    'dGFydBgIIAEoDjIoLnNleHl0ZXJtaW5hbC52MS5TZXNzaW9uU2V0dGluZ3MuUmVzdGFydFIHcm'
    'VzdGFydBIZCghkZWxheV9tcxgJIAEoBFIHZGVsYXlNcxo+ChBFbnZpcm9ubWVudEVudHJ5EhAK'
    'A2tleRgBIAEoCVIDa2V5EhQKBXZhbHVlGAIgASgJUgV2YWx1ZToCOAEiMAoHUmVzdGFydBIJCg'
    'VORVZFUhAAEg4KCk9OX0ZBSUxVUkUQARIKCgZBTFdBWVMQAkIKCghfcHJvZ3JhbUIUChJfd29y'
    'a2luZ19kaXJlY3Rvcnk=');

@$core.Deprecated('Use scrollbackRequestDescriptor instead')
const ScrollbackRequest$json = {
  '1': 'ScrollbackRequest',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.v1.SessionRef',
      '10': 'session'
    },
    {'1': 'offset', '3': 2, '4': 1, '5': 13, '10': 'offset'},
    {'1': 'limit', '3': 3, '4': 1, '5': 13, '10': 'limit'},
  ],
};

/// Descriptor for `ScrollbackRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List scrollbackRequestDescriptor = $convert.base64Decode(
    'ChFTY3JvbGxiYWNrUmVxdWVzdBI1CgdzZXNzaW9uGAEgASgLMhsuc2V4eXRlcm1pbmFsLnYxLl'
    'Nlc3Npb25SZWZSB3Nlc3Npb24SFgoGb2Zmc2V0GAIgASgNUgZvZmZzZXQSFAoFbGltaXQYAyAB'
    'KA1SBWxpbWl0');

@$core.Deprecated('Use scrollbackPageDescriptor instead')
const ScrollbackPage$json = {
  '1': 'ScrollbackPage',
  '2': [
    {
      '1': 'rows',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.v1.Row',
      '10': 'rows'
    },
    {'1': 'total_rows', '3': 2, '4': 1, '5': 13, '10': 'totalRows'},
    {'1': 'next_offset', '3': 3, '4': 1, '5': 13, '10': 'nextOffset'},
  ],
};

/// Descriptor for `ScrollbackPage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List scrollbackPageDescriptor = $convert.base64Decode(
    'Cg5TY3JvbGxiYWNrUGFnZRIoCgRyb3dzGAEgAygLMhQuc2V4eXRlcm1pbmFsLnYxLlJvd1IEcm'
    '93cxIdCgp0b3RhbF9yb3dzGAIgASgNUgl0b3RhbFJvd3MSHwoLbmV4dF9vZmZzZXQYAyABKA1S'
    'Cm5leHRPZmZzZXQ=');

@$core.Deprecated('Use bufferChunkDescriptor instead')
const BufferChunk$json = {
  '1': 'BufferChunk',
  '2': [
    {'1': 'alternate', '3': 1, '4': 1, '5': 8, '10': 'alternate'},
    {
      '1': 'rows',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.v1.Row',
      '10': 'rows'
    },
  ],
};

/// Descriptor for `BufferChunk`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List bufferChunkDescriptor = $convert.base64Decode(
    'CgtCdWZmZXJDaHVuaxIcCglhbHRlcm5hdGUYASABKAhSCWFsdGVybmF0ZRIoCgRyb3dzGAIgAy'
    'gLMhQuc2V4eXRlcm1pbmFsLnYxLlJvd1IEcm93cw==');

@$core.Deprecated('Use workspaceRefDescriptor instead')
const WorkspaceRef$json = {
  '1': 'WorkspaceRef',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `WorkspaceRef`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List workspaceRefDescriptor =
    $convert.base64Decode('CgxXb3Jrc3BhY2VSZWYSEgoEbmFtZRgBIAEoCVIEbmFtZQ==');

@$core.Deprecated('Use renameWorkspaceRequestDescriptor instead')
const RenameWorkspaceRequest$json = {
  '1': 'RenameWorkspaceRequest',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'new_name', '3': 2, '4': 1, '5': 9, '10': 'newName'},
  ],
};

/// Descriptor for `RenameWorkspaceRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List renameWorkspaceRequestDescriptor =
    $convert.base64Decode(
        'ChZSZW5hbWVXb3Jrc3BhY2VSZXF1ZXN0EhIKBG5hbWUYASABKAlSBG5hbWUSGQoIbmV3X25hbW'
        'UYAiABKAlSB25ld05hbWU=');

@$core.Deprecated('Use changeNoticeDescriptor instead')
const ChangeNotice$json = {
  '1': 'ChangeNotice',
  '2': [
    {'1': 'revision', '3': 1, '4': 1, '5': 4, '10': 'revision'},
    {
      '1': 'workspace',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'workspace',
      '17': true
    },
    {
      '1': 'session',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'session',
      '17': true
    },
  ],
  '8': [
    {'1': '_workspace'},
    {'1': '_session'},
  ],
};

/// Descriptor for `ChangeNotice`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List changeNoticeDescriptor = $convert.base64Decode(
    'CgxDaGFuZ2VOb3RpY2USGgoIcmV2aXNpb24YASABKARSCHJldmlzaW9uEiEKCXdvcmtzcGFjZR'
    'gCIAEoCUgAUgl3b3Jrc3BhY2WIAQESHQoHc2Vzc2lvbhgDIAEoCUgBUgdzZXNzaW9uiAEBQgwK'
    'Cl93b3Jrc3BhY2VCCgoIX3Nlc3Npb24=');
