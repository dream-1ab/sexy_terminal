// This is a generated file - do not edit.
//
// Generated from terminal.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class MouseMode extends $pb.ProtobufEnum {
  static const MouseMode MOUSE_OFF =
      MouseMode._(0, _omitEnumNames ? '' : 'MOUSE_OFF');
  static const MouseMode MOUSE_PRESS =
      MouseMode._(1, _omitEnumNames ? '' : 'MOUSE_PRESS');
  static const MouseMode MOUSE_PRESS_RELEASE =
      MouseMode._(2, _omitEnumNames ? '' : 'MOUSE_PRESS_RELEASE');
  static const MouseMode MOUSE_DRAG =
      MouseMode._(3, _omitEnumNames ? '' : 'MOUSE_DRAG');
  static const MouseMode MOUSE_ANY_MOTION =
      MouseMode._(4, _omitEnumNames ? '' : 'MOUSE_ANY_MOTION');

  static const $core.List<MouseMode> values = <MouseMode>[
    MOUSE_OFF,
    MOUSE_PRESS,
    MOUSE_PRESS_RELEASE,
    MOUSE_DRAG,
    MOUSE_ANY_MOTION,
  ];

  static final $core.List<MouseMode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static MouseMode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MouseMode._(super.value, super.name);
}

class MouseEncoding extends $pb.ProtobufEnum {
  static const MouseEncoding MOUSE_LEGACY =
      MouseEncoding._(0, _omitEnumNames ? '' : 'MOUSE_LEGACY');
  static const MouseEncoding MOUSE_UTF8 =
      MouseEncoding._(1, _omitEnumNames ? '' : 'MOUSE_UTF8');
  static const MouseEncoding MOUSE_SGR =
      MouseEncoding._(2, _omitEnumNames ? '' : 'MOUSE_SGR');

  static const $core.List<MouseEncoding> values = <MouseEncoding>[
    MOUSE_LEGACY,
    MOUSE_UTF8,
    MOUSE_SGR,
  ];

  static final $core.List<MouseEncoding?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static MouseEncoding? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MouseEncoding._(super.value, super.name);
}

class Key_Kind extends $pb.ProtobufEnum {
  static const Key_Kind CHARACTER =
      Key_Kind._(0, _omitEnumNames ? '' : 'CHARACTER');
  static const Key_Kind UP = Key_Kind._(1, _omitEnumNames ? '' : 'UP');
  static const Key_Kind DOWN = Key_Kind._(2, _omitEnumNames ? '' : 'DOWN');
  static const Key_Kind LEFT = Key_Kind._(3, _omitEnumNames ? '' : 'LEFT');
  static const Key_Kind RIGHT = Key_Kind._(4, _omitEnumNames ? '' : 'RIGHT');
  static const Key_Kind ENTER = Key_Kind._(5, _omitEnumNames ? '' : 'ENTER');
  static const Key_Kind BACKSPACE =
      Key_Kind._(6, _omitEnumNames ? '' : 'BACKSPACE');
  static const Key_Kind TAB = Key_Kind._(7, _omitEnumNames ? '' : 'TAB');
  static const Key_Kind ESCAPE = Key_Kind._(8, _omitEnumNames ? '' : 'ESCAPE');

  static const $core.List<Key_Kind> values = <Key_Kind>[
    CHARACTER,
    UP,
    DOWN,
    LEFT,
    RIGHT,
    ENTER,
    BACKSPACE,
    TAB,
    ESCAPE,
  ];

  static final $core.List<Key_Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 8);
  static Key_Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Key_Kind._(super.value, super.name);
}

class SessionSettings_Restart extends $pb.ProtobufEnum {
  static const SessionSettings_Restart NEVER =
      SessionSettings_Restart._(0, _omitEnumNames ? '' : 'NEVER');
  static const SessionSettings_Restart ON_FAILURE =
      SessionSettings_Restart._(1, _omitEnumNames ? '' : 'ON_FAILURE');
  static const SessionSettings_Restart ALWAYS =
      SessionSettings_Restart._(2, _omitEnumNames ? '' : 'ALWAYS');

  static const $core.List<SessionSettings_Restart> values =
      <SessionSettings_Restart>[
    NEVER,
    ON_FAILURE,
    ALWAYS,
  ];

  static final $core.List<SessionSettings_Restart?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static SessionSettings_Restart? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SessionSettings_Restart._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
