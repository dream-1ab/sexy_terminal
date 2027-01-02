// This is a generated file - do not edit.
//
// Generated from acp.proto.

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

@$core.Deprecated('Use availabilityDescriptor instead')
const Availability$json = {
  '1': 'Availability',
  '2': [
    {'1': 'AVAILABILITY_UNSPECIFIED', '2': 0},
    {'1': 'READY', '2': 1},
    {'1': 'MISSING', '2': 2},
    {'1': 'UNSUPPORTED_PLATFORM', '2': 3},
  ],
};

/// Descriptor for `Availability`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List availabilityDescriptor = $convert.base64Decode(
    'CgxBdmFpbGFiaWxpdHkSHAoYQVZBSUxBQklMSVRZX1VOU1BFQ0lGSUVEEAASCQoFUkVBRFkQAR'
    'ILCgdNSVNTSU5HEAISGAoUVU5TVVBQT1JURURfUExBVEZPUk0QAw==');

@$core.Deprecated('Use conversationStateDescriptor instead')
const ConversationState$json = {
  '1': 'ConversationState',
  '2': [
    {'1': 'CONVERSATION_STATE_UNSPECIFIED', '2': 0},
    {'1': 'IDLE', '2': 1},
    {'1': 'RUNNING', '2': 2},
    {'1': 'CANCELLING', '2': 3},
    {'1': 'CLOSED', '2': 4},
    {'1': 'FAILED', '2': 5},
    {'1': 'STOPPED', '2': 6},
    {'1': 'STARTING', '2': 7},
  ],
};

/// Descriptor for `ConversationState`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List conversationStateDescriptor = $convert.base64Decode(
    'ChFDb252ZXJzYXRpb25TdGF0ZRIiCh5DT05WRVJTQVRJT05fU1RBVEVfVU5TUEVDSUZJRUQQAB'
    'IICgRJRExFEAESCwoHUlVOTklORxACEg4KCkNBTkNFTExJTkcQAxIKCgZDTE9TRUQQBBIKCgZG'
    'QUlMRUQQBRILCgdTVE9QUEVEEAYSDAoIU1RBUlRJTkcQBw==');

@$core.Deprecated('Use agentSessionRefDescriptor instead')
const AgentSessionRef$json = {
  '1': 'AgentSessionRef',
  '2': [
    {'1': 'agent_id', '3': 1, '4': 1, '5': 9, '10': 'agentId'},
    {'1': 'session_id', '3': 2, '4': 1, '5': 9, '10': 'sessionId'},
    {
      '1': 'working_directory',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'workingDirectory'
    },
  ],
};

/// Descriptor for `AgentSessionRef`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List agentSessionRefDescriptor = $convert.base64Decode(
    'Cg9BZ2VudFNlc3Npb25SZWYSGQoIYWdlbnRfaWQYASABKAlSB2FnZW50SWQSHQoKc2Vzc2lvbl'
    '9pZBgCIAEoCVIJc2Vzc2lvbklkEisKEXdvcmtpbmdfZGlyZWN0b3J5GAMgASgJUhB3b3JraW5n'
    'RGlyZWN0b3J5');

@$core.Deprecated('Use forkAgentSessionResponseDescriptor instead')
const ForkAgentSessionResponse$json = {
  '1': 'ForkAgentSessionResponse',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.AgentSessionRef',
      '9': 0,
      '10': 'session'
    },
    {
      '1': 'unsupported_reason',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'unsupportedReason'
    },
  ],
  '8': [
    {'1': 'outcome'},
  ],
};

/// Descriptor for `ForkAgentSessionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List forkAgentSessionResponseDescriptor = $convert.base64Decode(
    'ChhGb3JrQWdlbnRTZXNzaW9uUmVzcG9uc2USQAoHc2Vzc2lvbhgBIAEoCzIkLnNleHl0ZXJtaW'
    '5hbC5hY3AudjEuQWdlbnRTZXNzaW9uUmVmSABSB3Nlc3Npb24SLwoSdW5zdXBwb3J0ZWRfcmVh'
    'c29uGAIgASgJSABSEXVuc3VwcG9ydGVkUmVhc29uQgkKB291dGNvbWU=');

@$core.Deprecated('Use listAgentSessionsRequestDescriptor instead')
const ListAgentSessionsRequest$json = {
  '1': 'ListAgentSessionsRequest',
  '2': [
    {'1': 'agent_id', '3': 1, '4': 1, '5': 9, '10': 'agentId'},
    {
      '1': 'working_directory',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'workingDirectory',
      '17': true
    },
    {'1': 'cursor', '3': 3, '4': 1, '5': 9, '9': 1, '10': 'cursor', '17': true},
  ],
  '8': [
    {'1': '_working_directory'},
    {'1': '_cursor'},
  ],
};

/// Descriptor for `ListAgentSessionsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listAgentSessionsRequestDescriptor = $convert.base64Decode(
    'ChhMaXN0QWdlbnRTZXNzaW9uc1JlcXVlc3QSGQoIYWdlbnRfaWQYASABKAlSB2FnZW50SWQSMA'
    'oRd29ya2luZ19kaXJlY3RvcnkYAiABKAlIAFIQd29ya2luZ0RpcmVjdG9yeYgBARIbCgZjdXJz'
    'b3IYAyABKAlIAVIGY3Vyc29yiAEBQhQKEl93b3JraW5nX2RpcmVjdG9yeUIJCgdfY3Vyc29y');

@$core.Deprecated('Use agentSessionInfoDescriptor instead')
const AgentSessionInfo$json = {
  '1': 'AgentSessionInfo',
  '2': [
    {
      '1': 'session',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.AgentSessionRef',
      '10': 'session'
    },
    {'1': 'title', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {
      '1': 'updated_at',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'updatedAt',
      '17': true
    },
    {
      '1': 'conversation',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Conversation',
      '10': 'conversation'
    },
  ],
  '8': [
    {'1': '_title'},
    {'1': '_updated_at'},
  ],
};

/// Descriptor for `AgentSessionInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List agentSessionInfoDescriptor = $convert.base64Decode(
    'ChBBZ2VudFNlc3Npb25JbmZvEj4KB3Nlc3Npb24YASABKAsyJC5zZXh5dGVybWluYWwuYWNwLn'
    'YxLkFnZW50U2Vzc2lvblJlZlIHc2Vzc2lvbhIZCgV0aXRsZRgCIAEoCUgAUgV0aXRsZYgBARIi'
    'Cgp1cGRhdGVkX2F0GAMgASgJSAFSCXVwZGF0ZWRBdIgBARJFCgxjb252ZXJzYXRpb24YBCABKA'
    'syIS5zZXh5dGVybWluYWwuYWNwLnYxLkNvbnZlcnNhdGlvblIMY29udmVyc2F0aW9uQggKBl90'
    'aXRsZUINCgtfdXBkYXRlZF9hdA==');

@$core.Deprecated('Use listAgentSessionsResponseDescriptor instead')
const ListAgentSessionsResponse$json = {
  '1': 'ListAgentSessionsResponse',
  '2': [
    {
      '1': 'sessions',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.AgentSessionInfo',
      '10': 'sessions'
    },
    {
      '1': 'next_cursor',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'nextCursor',
      '17': true
    },
  ],
  '8': [
    {'1': '_next_cursor'},
  ],
};

/// Descriptor for `ListAgentSessionsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listAgentSessionsResponseDescriptor = $convert.base64Decode(
    'ChlMaXN0QWdlbnRTZXNzaW9uc1Jlc3BvbnNlEkEKCHNlc3Npb25zGAEgAygLMiUuc2V4eXRlcm'
    '1pbmFsLmFjcC52MS5BZ2VudFNlc3Npb25JbmZvUghzZXNzaW9ucxIkCgtuZXh0X2N1cnNvchgC'
    'IAEoCUgAUgpuZXh0Q3Vyc29yiAEBQg4KDF9uZXh0X2N1cnNvcg==');

@$core.Deprecated('Use listAgentsRequestDescriptor instead')
const ListAgentsRequest$json = {
  '1': 'ListAgentsRequest',
};

/// Descriptor for `ListAgentsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listAgentsRequestDescriptor =
    $convert.base64Decode('ChFMaXN0QWdlbnRzUmVxdWVzdA==');

@$core.Deprecated('Use listAgentsResponseDescriptor instead')
const ListAgentsResponse$json = {
  '1': 'ListAgentsResponse',
  '2': [
    {
      '1': 'agents',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Agent',
      '10': 'agents'
    },
  ],
};

/// Descriptor for `ListAgentsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listAgentsResponseDescriptor = $convert.base64Decode(
    'ChJMaXN0QWdlbnRzUmVzcG9uc2USMgoGYWdlbnRzGAEgAygLMhouc2V4eXRlcm1pbmFsLmFjcC'
    '52MS5BZ2VudFIGYWdlbnRz');

@$core.Deprecated('Use agentDescriptor instead')
const Agent$json = {
  '1': 'Agent',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'availability',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.acp.v1.Availability',
      '10': 'availability'
    },
    {
      '1': 'install_instructions',
      '3': 4,
      '4': 3,
      '5': 9,
      '10': 'installInstructions'
    },
    {'1': 'setup_url', '3': 5, '4': 1, '5': 9, '10': 'setupUrl'},
  ],
};

/// Descriptor for `Agent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List agentDescriptor = $convert.base64Decode(
    'CgVBZ2VudBIOCgJpZBgBIAEoCVICaWQSEgoEbmFtZRgCIAEoCVIEbmFtZRJFCgxhdmFpbGFiaW'
    'xpdHkYAyABKA4yIS5zZXh5dGVybWluYWwuYWNwLnYxLkF2YWlsYWJpbGl0eVIMYXZhaWxhYmls'
    'aXR5EjEKFGluc3RhbGxfaW5zdHJ1Y3Rpb25zGAQgAygJUhNpbnN0YWxsSW5zdHJ1Y3Rpb25zEh'
    'sKCXNldHVwX3VybBgFIAEoCVIIc2V0dXBVcmw=');

@$core.Deprecated('Use listConversationsRequestDescriptor instead')
const ListConversationsRequest$json = {
  '1': 'ListConversationsRequest',
};

/// Descriptor for `ListConversationsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listConversationsRequestDescriptor =
    $convert.base64Decode('ChhMaXN0Q29udmVyc2F0aW9uc1JlcXVlc3Q=');

@$core.Deprecated('Use listConversationsResponseDescriptor instead')
const ListConversationsResponse$json = {
  '1': 'ListConversationsResponse',
  '2': [
    {
      '1': 'conversations',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Conversation',
      '10': 'conversations'
    },
  ],
};

/// Descriptor for `ListConversationsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listConversationsResponseDescriptor =
    $convert.base64Decode(
        'ChlMaXN0Q29udmVyc2F0aW9uc1Jlc3BvbnNlEkcKDWNvbnZlcnNhdGlvbnMYASADKAsyIS5zZX'
        'h5dGVybWluYWwuYWNwLnYxLkNvbnZlcnNhdGlvblINY29udmVyc2F0aW9ucw==');

@$core.Deprecated('Use createConversationRequestDescriptor instead')
const CreateConversationRequest$json = {
  '1': 'CreateConversationRequest',
  '2': [
    {'1': 'agent_id', '3': 1, '4': 1, '5': 9, '10': 'agentId'},
    {
      '1': 'absolute_path',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'absolutePath'
    },
    {
      '1': 'home',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.HomeDirectory',
      '9': 0,
      '10': 'home'
    },
  ],
  '8': [
    {'1': 'location'},
  ],
};

/// Descriptor for `CreateConversationRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List createConversationRequestDescriptor = $convert.base64Decode(
    'ChlDcmVhdGVDb252ZXJzYXRpb25SZXF1ZXN0EhkKCGFnZW50X2lkGAEgASgJUgdhZ2VudElkEi'
    'UKDWFic29sdXRlX3BhdGgYAiABKAlIAFIMYWJzb2x1dGVQYXRoEjgKBGhvbWUYAyABKAsyIi5z'
    'ZXh5dGVybWluYWwuYWNwLnYxLkhvbWVEaXJlY3RvcnlIAFIEaG9tZUIKCghsb2NhdGlvbg==');

@$core.Deprecated('Use homeDirectoryDescriptor instead')
const HomeDirectory$json = {
  '1': 'HomeDirectory',
};

/// Descriptor for `HomeDirectory`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List homeDirectoryDescriptor =
    $convert.base64Decode('Cg1Ib21lRGlyZWN0b3J5');

@$core.Deprecated('Use listWorkspaceAgentsRequestDescriptor instead')
const ListWorkspaceAgentsRequest$json = {
  '1': 'ListWorkspaceAgentsRequest',
  '2': [
    {'1': 'workspace', '3': 1, '4': 1, '5': 9, '10': 'workspace'},
  ],
};

/// Descriptor for `ListWorkspaceAgentsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listWorkspaceAgentsRequestDescriptor =
    $convert.base64Decode(
        'ChpMaXN0V29ya3NwYWNlQWdlbnRzUmVxdWVzdBIcCgl3b3Jrc3BhY2UYASABKAlSCXdvcmtzcG'
        'FjZQ==');

@$core.Deprecated('Use listWorkspaceAgentsResponseDescriptor instead')
const ListWorkspaceAgentsResponse$json = {
  '1': 'ListWorkspaceAgentsResponse',
  '2': [
    {
      '1': 'agents',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.WorkspaceAgent',
      '10': 'agents'
    },
  ],
};

/// Descriptor for `ListWorkspaceAgentsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listWorkspaceAgentsResponseDescriptor =
    $convert.base64Decode(
        'ChtMaXN0V29ya3NwYWNlQWdlbnRzUmVzcG9uc2USOwoGYWdlbnRzGAEgAygLMiMuc2V4eXRlcm'
        '1pbmFsLmFjcC52MS5Xb3Jrc3BhY2VBZ2VudFIGYWdlbnRz');

@$core.Deprecated('Use setWorkspaceAgentRequestDescriptor instead')
const SetWorkspaceAgentRequest$json = {
  '1': 'SetWorkspaceAgentRequest',
  '2': [
    {'1': 'workspace', '3': 1, '4': 1, '5': 9, '10': 'workspace'},
    {'1': 'id', '3': 2, '4': 1, '5': 9, '9': 0, '10': 'id', '17': true},
    {'1': 'agent_id', '3': 3, '4': 1, '5': 9, '10': 'agentId'},
    {'1': 'session_id', '3': 4, '4': 1, '5': 9, '10': 'sessionId'},
  ],
  '8': [
    {'1': '_id'},
  ],
};

/// Descriptor for `SetWorkspaceAgentRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setWorkspaceAgentRequestDescriptor = $convert.base64Decode(
    'ChhTZXRXb3Jrc3BhY2VBZ2VudFJlcXVlc3QSHAoJd29ya3NwYWNlGAEgASgJUgl3b3Jrc3BhY2'
    'USEwoCaWQYAiABKAlIAFICaWSIAQESGQoIYWdlbnRfaWQYAyABKAlSB2FnZW50SWQSHQoKc2Vz'
    'c2lvbl9pZBgEIAEoCVIJc2Vzc2lvbklkQgUKA19pZA==');

@$core.Deprecated('Use workspaceAgentRefDescriptor instead')
const WorkspaceAgentRef$json = {
  '1': 'WorkspaceAgentRef',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `WorkspaceAgentRef`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List workspaceAgentRefDescriptor =
    $convert.base64Decode('ChFXb3Jrc3BhY2VBZ2VudFJlZhIOCgJpZBgBIAEoCVICaWQ=');

@$core.Deprecated('Use workspaceAgentDescriptor instead')
const WorkspaceAgent$json = {
  '1': 'WorkspaceAgent',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'agent_id', '3': 2, '4': 1, '5': 9, '10': 'agentId'},
    {'1': 'session_id', '3': 3, '4': 1, '5': 9, '10': 'sessionId'},
  ],
};

/// Descriptor for `WorkspaceAgent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List workspaceAgentDescriptor = $convert.base64Decode(
    'Cg5Xb3Jrc3BhY2VBZ2VudBIOCgJpZBgBIAEoCVICaWQSGQoIYWdlbnRfaWQYAiABKAlSB2FnZW'
    '50SWQSHQoKc2Vzc2lvbl9pZBgDIAEoCVIJc2Vzc2lvbklk');

@$core.Deprecated('Use conversationRefDescriptor instead')
const ConversationRef$json = {
  '1': 'ConversationRef',
  '2': [
    {'1': 'conversation_id', '3': 1, '4': 1, '5': 9, '10': 'conversationId'},
  ],
};

/// Descriptor for `ConversationRef`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationRefDescriptor = $convert.base64Decode(
    'Cg9Db252ZXJzYXRpb25SZWYSJwoPY29udmVyc2F0aW9uX2lkGAEgASgJUg5jb252ZXJzYXRpb2'
    '5JZA==');

@$core.Deprecated('Use conversationDescriptor instead')
const Conversation$json = {
  '1': 'Conversation',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'agent_id', '3': 2, '4': 1, '5': 9, '10': 'agentId'},
    {
      '1': 'working_directory',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'workingDirectory'
    },
    {
      '1': 'state',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.sexyterminal.acp.v1.ConversationState',
      '10': 'state'
    },
    {'1': 'steering', '3': 5, '4': 1, '5': 8, '10': 'steering'},
    {'1': 'queued_prompts', '3': 6, '4': 1, '5': 13, '10': 'queuedPrompts'},
    {'1': 'error', '3': 7, '4': 1, '5': 9, '10': 'error'},
    {
      '1': 'agent_session_id',
      '3': 9,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'agentSessionId',
      '17': true
    },
    {'1': 'attached_views', '3': 10, '4': 1, '5': 13, '10': 'attachedViews'},
  ],
  '8': [
    {'1': '_agent_session_id'},
  ],
  '9': [
    {'1': 8, '2': 9},
  ],
};

/// Descriptor for `Conversation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationDescriptor = $convert.base64Decode(
    'CgxDb252ZXJzYXRpb24SDgoCaWQYASABKAlSAmlkEhkKCGFnZW50X2lkGAIgASgJUgdhZ2VudE'
    'lkEisKEXdvcmtpbmdfZGlyZWN0b3J5GAMgASgJUhB3b3JraW5nRGlyZWN0b3J5EjwKBXN0YXRl'
    'GAQgASgOMiYuc2V4eXRlcm1pbmFsLmFjcC52MS5Db252ZXJzYXRpb25TdGF0ZVIFc3RhdGUSGg'
    'oIc3RlZXJpbmcYBSABKAhSCHN0ZWVyaW5nEiUKDnF1ZXVlZF9wcm9tcHRzGAYgASgNUg1xdWV1'
    'ZWRQcm9tcHRzEhQKBWVycm9yGAcgASgJUgVlcnJvchItChBhZ2VudF9zZXNzaW9uX2lkGAkgAS'
    'gJSABSDmFnZW50U2Vzc2lvbklkiAEBEiUKDmF0dGFjaGVkX3ZpZXdzGAogASgNUg1hdHRhY2hl'
    'ZFZpZXdzQhMKEV9hZ2VudF9zZXNzaW9uX2lkSgQICBAJ');

@$core.Deprecated('Use sessionMetadataDescriptor instead')
const SessionMetadata$json = {
  '1': 'SessionMetadata',
  '2': [
    {
      '1': 'initialize_result_json',
      '3': 1,
      '4': 1,
      '5': 9,
      '10': 'initializeResultJson'
    },
    {
      '1': 'new_session_result_json',
      '3': 2,
      '4': 1,
      '5': 9,
      '10': 'newSessionResultJson'
    },
    {
      '1': 'config_options_json',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'configOptionsJson'
    },
    {'1': 'usage_json', '3': 4, '4': 1, '5': 9, '10': 'usageJson'},
    {
      '1': 'available_commands_json',
      '3': 5,
      '4': 1,
      '5': 9,
      '10': 'availableCommandsJson'
    },
    {
      '1': 'last_prompt_result_json',
      '3': 6,
      '4': 1,
      '5': 9,
      '10': 'lastPromptResultJson'
    },
    {
      '1': 'prompt_capabilities',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.PromptCapabilities',
      '10': 'promptCapabilities'
    },
    {
      '1': 'session_modes_json',
      '3': 8,
      '4': 1,
      '5': 9,
      '10': 'sessionModesJson'
    },
  ],
};

/// Descriptor for `SessionMetadata`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sessionMetadataDescriptor = $convert.base64Decode(
    'Cg9TZXNzaW9uTWV0YWRhdGESNAoWaW5pdGlhbGl6ZV9yZXN1bHRfanNvbhgBIAEoCVIUaW5pdG'
    'lhbGl6ZVJlc3VsdEpzb24SNQoXbmV3X3Nlc3Npb25fcmVzdWx0X2pzb24YAiABKAlSFG5ld1Nl'
    'c3Npb25SZXN1bHRKc29uEi4KE2NvbmZpZ19vcHRpb25zX2pzb24YAyABKAlSEWNvbmZpZ09wdG'
    'lvbnNKc29uEh0KCnVzYWdlX2pzb24YBCABKAlSCXVzYWdlSnNvbhI2ChdhdmFpbGFibGVfY29t'
    'bWFuZHNfanNvbhgFIAEoCVIVYXZhaWxhYmxlQ29tbWFuZHNKc29uEjUKF2xhc3RfcHJvbXB0X3'
    'Jlc3VsdF9qc29uGAYgASgJUhRsYXN0UHJvbXB0UmVzdWx0SnNvbhJYChNwcm9tcHRfY2FwYWJp'
    'bGl0aWVzGAcgASgLMicuc2V4eXRlcm1pbmFsLmFjcC52MS5Qcm9tcHRDYXBhYmlsaXRpZXNSEn'
    'Byb21wdENhcGFiaWxpdGllcxIsChJzZXNzaW9uX21vZGVzX2pzb24YCCABKAlSEHNlc3Npb25N'
    'b2Rlc0pzb24=');

@$core.Deprecated('Use setSessionModeRequestDescriptor instead')
const SetSessionModeRequest$json = {
  '1': 'SetSessionModeRequest',
  '2': [
    {'1': 'conversation_id', '3': 1, '4': 1, '5': 9, '10': 'conversationId'},
    {'1': 'mode_id', '3': 2, '4': 1, '5': 9, '10': 'modeId'},
  ],
};

/// Descriptor for `SetSessionModeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setSessionModeRequestDescriptor = $convert.base64Decode(
    'ChVTZXRTZXNzaW9uTW9kZVJlcXVlc3QSJwoPY29udmVyc2F0aW9uX2lkGAEgASgJUg5jb252ZX'
    'JzYXRpb25JZBIXCgdtb2RlX2lkGAIgASgJUgZtb2RlSWQ=');

@$core.Deprecated('Use setSessionConfigOptionRequestDescriptor instead')
const SetSessionConfigOptionRequest$json = {
  '1': 'SetSessionConfigOptionRequest',
  '2': [
    {'1': 'conversation_id', '3': 1, '4': 1, '5': 9, '10': 'conversationId'},
    {'1': 'config_id', '3': 2, '4': 1, '5': 9, '10': 'configId'},
    {'1': 'select_value', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'selectValue'},
    {
      '1': 'boolean_value',
      '3': 4,
      '4': 1,
      '5': 8,
      '9': 0,
      '10': 'booleanValue'
    },
  ],
  '8': [
    {'1': 'value'},
  ],
};

/// Descriptor for `SetSessionConfigOptionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setSessionConfigOptionRequestDescriptor = $convert.base64Decode(
    'Ch1TZXRTZXNzaW9uQ29uZmlnT3B0aW9uUmVxdWVzdBInCg9jb252ZXJzYXRpb25faWQYASABKA'
    'lSDmNvbnZlcnNhdGlvbklkEhsKCWNvbmZpZ19pZBgCIAEoCVIIY29uZmlnSWQSIwoMc2VsZWN0'
    'X3ZhbHVlGAMgASgJSABSC3NlbGVjdFZhbHVlEiUKDWJvb2xlYW5fdmFsdWUYBCABKAhIAFIMYm'
    '9vbGVhblZhbHVlQgcKBXZhbHVl');

@$core.Deprecated('Use sendPromptRequestDescriptor instead')
const SendPromptRequest$json = {
  '1': 'SendPromptRequest',
  '2': [
    {'1': 'conversation_id', '3': 1, '4': 1, '5': 9, '10': 'conversationId'},
    {'1': 'text', '3': 2, '4': 1, '5': 9, '10': 'text'},
    {'1': 'steer', '3': 3, '4': 1, '5': 8, '10': 'steer'},
    {
      '1': 'content',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.PromptContent',
      '10': 'content'
    },
  ],
};

/// Descriptor for `SendPromptRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sendPromptRequestDescriptor = $convert.base64Decode(
    'ChFTZW5kUHJvbXB0UmVxdWVzdBInCg9jb252ZXJzYXRpb25faWQYASABKAlSDmNvbnZlcnNhdG'
    'lvbklkEhIKBHRleHQYAiABKAlSBHRleHQSFAoFc3RlZXIYAyABKAhSBXN0ZWVyEjwKB2NvbnRl'
    'bnQYBCADKAsyIi5zZXh5dGVybWluYWwuYWNwLnYxLlByb21wdENvbnRlbnRSB2NvbnRlbnQ=');

@$core.Deprecated('Use promptCapabilitiesDescriptor instead')
const PromptCapabilities$json = {
  '1': 'PromptCapabilities',
  '2': [
    {'1': 'image', '3': 1, '4': 1, '5': 8, '10': 'image'},
    {'1': 'audio', '3': 2, '4': 1, '5': 8, '10': 'audio'},
    {'1': 'embedded_context', '3': 3, '4': 1, '5': 8, '10': 'embeddedContext'},
  ],
};

/// Descriptor for `PromptCapabilities`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List promptCapabilitiesDescriptor = $convert.base64Decode(
    'ChJQcm9tcHRDYXBhYmlsaXRpZXMSFAoFaW1hZ2UYASABKAhSBWltYWdlEhQKBWF1ZGlvGAIgAS'
    'gIUgVhdWRpbxIpChBlbWJlZGRlZF9jb250ZXh0GAMgASgIUg9lbWJlZGRlZENvbnRleHQ=');

@$core.Deprecated('Use promptContentDescriptor instead')
const PromptContent$json = {
  '1': 'PromptContent',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'text'},
    {
      '1': 'image',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.PromptMedia',
      '9': 0,
      '10': 'image'
    },
    {
      '1': 'audio',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.PromptMedia',
      '9': 0,
      '10': 'audio'
    },
    {
      '1': 'resource_link',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.PromptResourceLink',
      '9': 0,
      '10': 'resourceLink'
    },
    {
      '1': 'resource',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.PromptEmbeddedResource',
      '9': 0,
      '10': 'resource'
    },
  ],
  '8': [
    {'1': 'block'},
  ],
};

/// Descriptor for `PromptContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List promptContentDescriptor = $convert.base64Decode(
    'Cg1Qcm9tcHRDb250ZW50EhQKBHRleHQYASABKAlIAFIEdGV4dBI4CgVpbWFnZRgCIAEoCzIgLn'
    'NleHl0ZXJtaW5hbC5hY3AudjEuUHJvbXB0TWVkaWFIAFIFaW1hZ2USOAoFYXVkaW8YAyABKAsy'
    'IC5zZXh5dGVybWluYWwuYWNwLnYxLlByb21wdE1lZGlhSABSBWF1ZGlvEk4KDXJlc291cmNlX2'
    'xpbmsYBCABKAsyJy5zZXh5dGVybWluYWwuYWNwLnYxLlByb21wdFJlc291cmNlTGlua0gAUgxy'
    'ZXNvdXJjZUxpbmsSSQoIcmVzb3VyY2UYBSABKAsyKy5zZXh5dGVybWluYWwuYWNwLnYxLlByb2'
    '1wdEVtYmVkZGVkUmVzb3VyY2VIAFIIcmVzb3VyY2VCBwoFYmxvY2s=');

@$core.Deprecated('Use promptMediaDescriptor instead')
const PromptMedia$json = {
  '1': 'PromptMedia',
  '2': [
    {'1': 'data', '3': 1, '4': 1, '5': 12, '10': 'data'},
    {'1': 'mime_type', '3': 2, '4': 1, '5': 9, '10': 'mimeType'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `PromptMedia`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List promptMediaDescriptor = $convert.base64Decode(
    'CgtQcm9tcHRNZWRpYRISCgRkYXRhGAEgASgMUgRkYXRhEhsKCW1pbWVfdHlwZRgCIAEoCVIIbW'
    'ltZVR5cGUSEgoEbmFtZRgDIAEoCVIEbmFtZQ==');

@$core.Deprecated('Use promptResourceLinkDescriptor instead')
const PromptResourceLink$json = {
  '1': 'PromptResourceLink',
  '2': [
    {'1': 'uri', '3': 1, '4': 1, '5': 9, '10': 'uri'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'mime_type',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'mimeType',
      '17': true
    },
    {'1': 'size', '3': 4, '4': 1, '5': 3, '9': 1, '10': 'size', '17': true},
    {
      '1': 'description',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'description',
      '17': true
    },
  ],
  '8': [
    {'1': '_mime_type'},
    {'1': '_size'},
    {'1': '_description'},
  ],
};

/// Descriptor for `PromptResourceLink`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List promptResourceLinkDescriptor = $convert.base64Decode(
    'ChJQcm9tcHRSZXNvdXJjZUxpbmsSEAoDdXJpGAEgASgJUgN1cmkSEgoEbmFtZRgCIAEoCVIEbm'
    'FtZRIgCgltaW1lX3R5cGUYAyABKAlIAFIIbWltZVR5cGWIAQESFwoEc2l6ZRgEIAEoA0gBUgRz'
    'aXpliAEBEiUKC2Rlc2NyaXB0aW9uGAUgASgJSAJSC2Rlc2NyaXB0aW9uiAEBQgwKCl9taW1lX3'
    'R5cGVCBwoFX3NpemVCDgoMX2Rlc2NyaXB0aW9u');

@$core.Deprecated('Use promptEmbeddedResourceDescriptor instead')
const PromptEmbeddedResource$json = {
  '1': 'PromptEmbeddedResource',
  '2': [
    {'1': 'uri', '3': 1, '4': 1, '5': 9, '10': 'uri'},
    {
      '1': 'mime_type',
      '3': 2,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'mimeType',
      '17': true
    },
    {'1': 'text', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'text'},
    {'1': 'blob', '3': 4, '4': 1, '5': 12, '9': 0, '10': 'blob'},
  ],
  '8': [
    {'1': 'data'},
    {'1': '_mime_type'},
  ],
};

/// Descriptor for `PromptEmbeddedResource`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List promptEmbeddedResourceDescriptor = $convert.base64Decode(
    'ChZQcm9tcHRFbWJlZGRlZFJlc291cmNlEhAKA3VyaRgBIAEoCVIDdXJpEiAKCW1pbWVfdHlwZR'
    'gCIAEoCUgBUghtaW1lVHlwZYgBARIUCgR0ZXh0GAMgASgJSABSBHRleHQSFAoEYmxvYhgEIAEo'
    'DEgAUgRibG9iQgYKBGRhdGFCDAoKX21pbWVfdHlwZQ==');

@$core.Deprecated('Use elicitationDescriptor instead')
const Elicitation$json = {
  '1': 'Elicitation',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'message', '3': 2, '4': 1, '5': 9, '10': 'message'},
    {'1': 'schema_json', '3': 3, '4': 1, '5': 9, '10': 'schemaJson'},
  ],
};

/// Descriptor for `Elicitation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List elicitationDescriptor = $convert.base64Decode(
    'CgtFbGljaXRhdGlvbhIOCgJpZBgBIAEoCVICaWQSGAoHbWVzc2FnZRgCIAEoCVIHbWVzc2FnZR'
    'IfCgtzY2hlbWFfanNvbhgDIAEoCVIKc2NoZW1hSnNvbg==');

@$core.Deprecated('Use answerElicitationRequestDescriptor instead')
const AnswerElicitationRequest$json = {
  '1': 'AnswerElicitationRequest',
  '2': [
    {'1': 'conversation_id', '3': 1, '4': 1, '5': 9, '10': 'conversationId'},
    {'1': 'elicitation_id', '3': 2, '4': 1, '5': 9, '10': 'elicitationId'},
    {'1': 'content_json', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'contentJson'},
    {
      '1': 'decline',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.DeclineElicitation',
      '9': 0,
      '10': 'decline'
    },
  ],
  '8': [
    {'1': 'answer'},
  ],
};

/// Descriptor for `AnswerElicitationRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List answerElicitationRequestDescriptor = $convert.base64Decode(
    'ChhBbnN3ZXJFbGljaXRhdGlvblJlcXVlc3QSJwoPY29udmVyc2F0aW9uX2lkGAEgASgJUg5jb2'
    '52ZXJzYXRpb25JZBIlCg5lbGljaXRhdGlvbl9pZBgCIAEoCVINZWxpY2l0YXRpb25JZBIjCgxj'
    'b250ZW50X2pzb24YAyABKAlIAFILY29udGVudEpzb24SQwoHZGVjbGluZRgEIAEoCzInLnNleH'
    'l0ZXJtaW5hbC5hY3AudjEuRGVjbGluZUVsaWNpdGF0aW9uSABSB2RlY2xpbmVCCAoGYW5zd2Vy');

@$core.Deprecated('Use declineElicitationDescriptor instead')
const DeclineElicitation$json = {
  '1': 'DeclineElicitation',
};

/// Descriptor for `DeclineElicitation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List declineElicitationDescriptor =
    $convert.base64Decode('ChJEZWNsaW5lRWxpY2l0YXRpb24=');

@$core.Deprecated('Use answerPermissionRequestDescriptor instead')
const AnswerPermissionRequest$json = {
  '1': 'AnswerPermissionRequest',
  '2': [
    {'1': 'conversation_id', '3': 1, '4': 1, '5': 9, '10': 'conversationId'},
    {'1': 'permission_id', '3': 2, '4': 1, '5': 9, '10': 'permissionId'},
    {'1': 'option_id', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'optionId'},
    {
      '1': 'cancel',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.CancelPermission',
      '9': 0,
      '10': 'cancel'
    },
  ],
  '8': [
    {'1': 'answer'},
  ],
};

/// Descriptor for `AnswerPermissionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List answerPermissionRequestDescriptor = $convert.base64Decode(
    'ChdBbnN3ZXJQZXJtaXNzaW9uUmVxdWVzdBInCg9jb252ZXJzYXRpb25faWQYASABKAlSDmNvbn'
    'ZlcnNhdGlvbklkEiMKDXBlcm1pc3Npb25faWQYAiABKAlSDHBlcm1pc3Npb25JZBIdCglvcHRp'
    'b25faWQYAyABKAlIAFIIb3B0aW9uSWQSPwoGY2FuY2VsGAQgASgLMiUuc2V4eXRlcm1pbmFsLm'
    'FjcC52MS5DYW5jZWxQZXJtaXNzaW9uSABSBmNhbmNlbEIICgZhbnN3ZXI=');

@$core.Deprecated('Use cancelPermissionDescriptor instead')
const CancelPermission$json = {
  '1': 'CancelPermission',
};

/// Descriptor for `CancelPermission`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cancelPermissionDescriptor =
    $convert.base64Decode('ChBDYW5jZWxQZXJtaXNzaW9u');

@$core.Deprecated('Use acceptedDescriptor instead')
const Accepted$json = {
  '1': 'Accepted',
};

/// Descriptor for `Accepted`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List acceptedDescriptor =
    $convert.base64Decode('CghBY2NlcHRlZA==');

@$core.Deprecated('Use permissionDescriptor instead')
const Permission$json = {
  '1': 'Permission',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'tool_call_json', '3': 2, '4': 1, '5': 9, '10': 'toolCallJson'},
    {
      '1': 'options',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.PermissionOption',
      '10': 'options'
    },
    {'1': 'tool_call_id', '3': 4, '4': 1, '5': 9, '10': 'toolCallId'},
    {'1': 'title', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'title', '17': true},
    {
      '1': 'tool_kind',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'toolKind',
      '17': true
    },
    {
      '1': 'tool_status',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'toolStatus',
      '17': true
    },
    {
      '1': 'raw_input_json',
      '3': 8,
      '4': 1,
      '5': 9,
      '9': 3,
      '10': 'rawInputJson',
      '17': true
    },
    {
      '1': 'locations',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.ToolLocation',
      '10': 'locations'
    },
  ],
  '8': [
    {'1': '_title'},
    {'1': '_tool_kind'},
    {'1': '_tool_status'},
    {'1': '_raw_input_json'},
  ],
};

/// Descriptor for `Permission`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List permissionDescriptor = $convert.base64Decode(
    'CgpQZXJtaXNzaW9uEg4KAmlkGAEgASgJUgJpZBIkCg50b29sX2NhbGxfanNvbhgCIAEoCVIMdG'
    '9vbENhbGxKc29uEj8KB29wdGlvbnMYAyADKAsyJS5zZXh5dGVybWluYWwuYWNwLnYxLlBlcm1p'
    'c3Npb25PcHRpb25SB29wdGlvbnMSIAoMdG9vbF9jYWxsX2lkGAQgASgJUgp0b29sQ2FsbElkEh'
    'kKBXRpdGxlGAUgASgJSABSBXRpdGxliAEBEiAKCXRvb2xfa2luZBgGIAEoCUgBUgh0b29sS2lu'
    'ZIgBARIkCgt0b29sX3N0YXR1cxgHIAEoCUgCUgp0b29sU3RhdHVziAEBEikKDnJhd19pbnB1dF'
    '9qc29uGAggASgJSANSDHJhd0lucHV0SnNvbogBARI/Cglsb2NhdGlvbnMYCSADKAsyIS5zZXh5'
    'dGVybWluYWwuYWNwLnYxLlRvb2xMb2NhdGlvblIJbG9jYXRpb25zQggKBl90aXRsZUIMCgpfdG'
    '9vbF9raW5kQg4KDF90b29sX3N0YXR1c0IRCg9fcmF3X2lucHV0X2pzb24=');

@$core.Deprecated('Use toolLocationDescriptor instead')
const ToolLocation$json = {
  '1': 'ToolLocation',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'line', '3': 2, '4': 1, '5': 13, '9': 0, '10': 'line', '17': true},
  ],
  '8': [
    {'1': '_line'},
  ],
};

/// Descriptor for `ToolLocation`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List toolLocationDescriptor = $convert.base64Decode(
    'CgxUb29sTG9jYXRpb24SEgoEcGF0aBgBIAEoCVIEcGF0aBIXCgRsaW5lGAIgASgNSABSBGxpbm'
    'WIAQFCBwoFX2xpbmU=');

@$core.Deprecated('Use permissionOptionDescriptor instead')
const PermissionOption$json = {
  '1': 'PermissionOption',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'label', '3': 2, '4': 1, '5': 9, '10': 'label'},
    {'1': 'kind', '3': 3, '4': 1, '5': 9, '10': 'kind'},
  ],
};

/// Descriptor for `PermissionOption`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List permissionOptionDescriptor = $convert.base64Decode(
    'ChBQZXJtaXNzaW9uT3B0aW9uEg4KAmlkGAEgASgJUgJpZBIUCgVsYWJlbBgCIAEoCVIFbGFiZW'
    'wSEgoEa2luZBgDIAEoCVIEa2luZA==');

@$core.Deprecated('Use turnFinishedDescriptor instead')
const TurnFinished$json = {
  '1': 'TurnFinished',
  '2': [
    {'1': 'stop_reason', '3': 1, '4': 1, '5': 9, '10': 'stopReason'},
    {'1': 'error', '3': 2, '4': 1, '5': 9, '10': 'error'},
    {
      '1': 'elapsed_ms',
      '3': 3,
      '4': 1,
      '5': 4,
      '9': 0,
      '10': 'elapsedMs',
      '17': true
    },
  ],
  '8': [
    {'1': '_elapsed_ms'},
  ],
};

/// Descriptor for `TurnFinished`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List turnFinishedDescriptor = $convert.base64Decode(
    'CgxUdXJuRmluaXNoZWQSHwoLc3RvcF9yZWFzb24YASABKAlSCnN0b3BSZWFzb24SFAoFZXJyb3'
    'IYAiABKAlSBWVycm9yEiIKCmVsYXBzZWRfbXMYAyABKARIAFIJZWxhcHNlZE1ziAEBQg0KC19l'
    'bGFwc2VkX21z');

@$core.Deprecated('Use submittedPromptDescriptor instead')
const SubmittedPrompt$json = {
  '1': 'SubmittedPrompt',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
    {'1': 'steered', '3': 2, '4': 1, '5': 8, '10': 'steered'},
    {'1': 'attachments', '3': 3, '4': 3, '5': 9, '10': 'attachments'},
  ],
};

/// Descriptor for `SubmittedPrompt`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List submittedPromptDescriptor = $convert.base64Decode(
    'Cg9TdWJtaXR0ZWRQcm9tcHQSEgoEdGV4dBgBIAEoCVIEdGV4dBIYCgdzdGVlcmVkGAIgASgIUg'
    'dzdGVlcmVkEiAKC2F0dGFjaG1lbnRzGAMgAygJUgthdHRhY2htZW50cw==');

@$core.Deprecated('Use conversationSnapshotDescriptor instead')
const ConversationSnapshot$json = {
  '1': 'ConversationSnapshot',
  '2': [
    {
      '1': 'conversation',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Conversation',
      '10': 'conversation'
    },
    {
      '1': 'permissions',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Permission',
      '10': 'permissions'
    },
    {
      '1': 'history_truncated',
      '3': 3,
      '4': 1,
      '5': 8,
      '10': 'historyTruncated'
    },
    {
      '1': 'metadata',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.SessionMetadata',
      '10': 'metadata'
    },
    {
      '1': 'elicitations',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Elicitation',
      '10': 'elicitations'
    },
  ],
};

/// Descriptor for `ConversationSnapshot`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationSnapshotDescriptor = $convert.base64Decode(
    'ChRDb252ZXJzYXRpb25TbmFwc2hvdBJFCgxjb252ZXJzYXRpb24YASABKAsyIS5zZXh5dGVybW'
    'luYWwuYWNwLnYxLkNvbnZlcnNhdGlvblIMY29udmVyc2F0aW9uEkEKC3Blcm1pc3Npb25zGAIg'
    'AygLMh8uc2V4eXRlcm1pbmFsLmFjcC52MS5QZXJtaXNzaW9uUgtwZXJtaXNzaW9ucxIrChFoaX'
    'N0b3J5X3RydW5jYXRlZBgDIAEoCFIQaGlzdG9yeVRydW5jYXRlZBJACghtZXRhZGF0YRgEIAEo'
    'CzIkLnNleHl0ZXJtaW5hbC5hY3AudjEuU2Vzc2lvbk1ldGFkYXRhUghtZXRhZGF0YRJECgxlbG'
    'ljaXRhdGlvbnMYBSADKAsyIC5zZXh5dGVybWluYWwuYWNwLnYxLkVsaWNpdGF0aW9uUgxlbGlj'
    'aXRhdGlvbnM=');

@$core.Deprecated('Use conversationUpdateDescriptor instead')
const ConversationUpdate$json = {
  '1': 'ConversationUpdate',
  '2': [
    {
      '1': 'snapshot',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.ConversationSnapshot',
      '9': 0,
      '10': 'snapshot'
    },
    {
      '1': 'conversation',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Conversation',
      '9': 0,
      '10': 'conversation'
    },
    {
      '1': 'agent_update_json',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'agentUpdateJson'
    },
    {
      '1': 'permission',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Permission',
      '9': 0,
      '10': 'permission'
    },
    {
      '1': 'permission_resolved',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'permissionResolved'
    },
    {
      '1': 'prompt',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.SubmittedPrompt',
      '9': 0,
      '10': 'prompt'
    },
    {
      '1': 'turn_finished',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.TurnFinished',
      '9': 0,
      '10': 'turnFinished'
    },
    {
      '1': 'metadata',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.SessionMetadata',
      '9': 0,
      '10': 'metadata'
    },
    {'1': 'reset_replay', '3': 9, '4': 1, '5': 8, '9': 0, '10': 'resetReplay'},
    {
      '1': 'elicitation',
      '3': 10,
      '4': 1,
      '5': 11,
      '6': '.sexyterminal.acp.v1.Elicitation',
      '9': 0,
      '10': 'elicitation'
    },
    {
      '1': 'elicitation_resolved',
      '3': 11,
      '4': 1,
      '5': 9,
      '9': 0,
      '10': 'elicitationResolved'
    },
  ],
  '8': [
    {'1': 'update'},
  ],
};

/// Descriptor for `ConversationUpdate`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List conversationUpdateDescriptor = $convert.base64Decode(
    'ChJDb252ZXJzYXRpb25VcGRhdGUSRwoIc25hcHNob3QYASABKAsyKS5zZXh5dGVybWluYWwuYW'
    'NwLnYxLkNvbnZlcnNhdGlvblNuYXBzaG90SABSCHNuYXBzaG90EkcKDGNvbnZlcnNhdGlvbhgC'
    'IAEoCzIhLnNleHl0ZXJtaW5hbC5hY3AudjEuQ29udmVyc2F0aW9uSABSDGNvbnZlcnNhdGlvbh'
    'IsChFhZ2VudF91cGRhdGVfanNvbhgDIAEoCUgAUg9hZ2VudFVwZGF0ZUpzb24SQQoKcGVybWlz'
    'c2lvbhgEIAEoCzIfLnNleHl0ZXJtaW5hbC5hY3AudjEuUGVybWlzc2lvbkgAUgpwZXJtaXNzaW'
    '9uEjEKE3Blcm1pc3Npb25fcmVzb2x2ZWQYBSABKAlIAFIScGVybWlzc2lvblJlc29sdmVkEj4K'
    'BnByb21wdBgGIAEoCzIkLnNleHl0ZXJtaW5hbC5hY3AudjEuU3VibWl0dGVkUHJvbXB0SABSBn'
    'Byb21wdBJICg10dXJuX2ZpbmlzaGVkGAcgASgLMiEuc2V4eXRlcm1pbmFsLmFjcC52MS5UdXJu'
    'RmluaXNoZWRIAFIMdHVybkZpbmlzaGVkEkIKCG1ldGFkYXRhGAggASgLMiQuc2V4eXRlcm1pbm'
    'FsLmFjcC52MS5TZXNzaW9uTWV0YWRhdGFIAFIIbWV0YWRhdGESIwoMcmVzZXRfcmVwbGF5GAkg'
    'ASgISABSC3Jlc2V0UmVwbGF5EkQKC2VsaWNpdGF0aW9uGAogASgLMiAuc2V4eXRlcm1pbmFsLm'
    'FjcC52MS5FbGljaXRhdGlvbkgAUgtlbGljaXRhdGlvbhIzChRlbGljaXRhdGlvbl9yZXNvbHZl'
    'ZBgLIAEoCUgAUhNlbGljaXRhdGlvblJlc29sdmVkQggKBnVwZGF0ZQ==');
