// This is a generated file - do not edit.
//
// Generated from monitoring.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class GpuDiagnostic_Reason extends $pb.ProtobufEnum {
  static const GpuDiagnostic_Reason UNKNOWN =
      GpuDiagnostic_Reason._(0, _omitEnumNames ? '' : 'UNKNOWN');
  static const GpuDiagnostic_Reason UNSUPPORTED_PLATFORM =
      GpuDiagnostic_Reason._(1, _omitEnumNames ? '' : 'UNSUPPORTED_PLATFORM');
  static const GpuDiagnostic_Reason TOOL_NOT_FOUND =
      GpuDiagnostic_Reason._(2, _omitEnumNames ? '' : 'TOOL_NOT_FOUND');
  static const GpuDiagnostic_Reason TOOL_FAILED =
      GpuDiagnostic_Reason._(3, _omitEnumNames ? '' : 'TOOL_FAILED');
  static const GpuDiagnostic_Reason TOOL_TIMED_OUT =
      GpuDiagnostic_Reason._(4, _omitEnumNames ? '' : 'TOOL_TIMED_OUT');
  static const GpuDiagnostic_Reason NO_DEVICES =
      GpuDiagnostic_Reason._(5, _omitEnumNames ? '' : 'NO_DEVICES');
  static const GpuDiagnostic_Reason INVALID_OUTPUT =
      GpuDiagnostic_Reason._(6, _omitEnumNames ? '' : 'INVALID_OUTPUT');

  static const $core.List<GpuDiagnostic_Reason> values = <GpuDiagnostic_Reason>[
    UNKNOWN,
    UNSUPPORTED_PLATFORM,
    TOOL_NOT_FOUND,
    TOOL_FAILED,
    TOOL_TIMED_OUT,
    NO_DEVICES,
    INVALID_OUTPUT,
  ];

  static final $core.List<GpuDiagnostic_Reason?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static GpuDiagnostic_Reason? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const GpuDiagnostic_Reason._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
