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

import 'package:protobuf/protobuf.dart' as $pb;

class Availability extends $pb.ProtobufEnum {
  static const Availability AVAILABILITY_UNSPECIFIED =
      Availability._(0, _omitEnumNames ? '' : 'AVAILABILITY_UNSPECIFIED');
  static const Availability READY =
      Availability._(1, _omitEnumNames ? '' : 'READY');
  static const Availability MISSING =
      Availability._(2, _omitEnumNames ? '' : 'MISSING');
  static const Availability UNSUPPORTED_PLATFORM =
      Availability._(3, _omitEnumNames ? '' : 'UNSUPPORTED_PLATFORM');

  static const $core.List<Availability> values = <Availability>[
    AVAILABILITY_UNSPECIFIED,
    READY,
    MISSING,
    UNSUPPORTED_PLATFORM,
  ];

  static final $core.List<Availability?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static Availability? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Availability._(super.value, super.name);
}

class ConversationState extends $pb.ProtobufEnum {
  static const ConversationState CONVERSATION_STATE_UNSPECIFIED =
      ConversationState._(
          0, _omitEnumNames ? '' : 'CONVERSATION_STATE_UNSPECIFIED');
  static const ConversationState IDLE =
      ConversationState._(1, _omitEnumNames ? '' : 'IDLE');
  static const ConversationState RUNNING =
      ConversationState._(2, _omitEnumNames ? '' : 'RUNNING');
  static const ConversationState CANCELLING =
      ConversationState._(3, _omitEnumNames ? '' : 'CANCELLING');
  static const ConversationState CLOSED =
      ConversationState._(4, _omitEnumNames ? '' : 'CLOSED');
  static const ConversationState FAILED =
      ConversationState._(5, _omitEnumNames ? '' : 'FAILED');
  static const ConversationState STOPPED =
      ConversationState._(6, _omitEnumNames ? '' : 'STOPPED');
  static const ConversationState STARTING =
      ConversationState._(7, _omitEnumNames ? '' : 'STARTING');

  static const $core.List<ConversationState> values = <ConversationState>[
    CONVERSATION_STATE_UNSPECIFIED,
    IDLE,
    RUNNING,
    CANCELLING,
    CLOSED,
    FAILED,
    STOPPED,
    STARTING,
  ];

  static final $core.List<ConversationState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static ConversationState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ConversationState._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
