// This is a generated file - do not edit.
//
// Generated from filesystem.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class FileKind extends $pb.ProtobufEnum {
  static const FileKind FILE_KIND_UNSPECIFIED =
      FileKind._(0, _omitEnumNames ? '' : 'FILE_KIND_UNSPECIFIED');
  static const FileKind FILE_KIND_FILE =
      FileKind._(1, _omitEnumNames ? '' : 'FILE_KIND_FILE');
  static const FileKind FILE_KIND_DIRECTORY =
      FileKind._(2, _omitEnumNames ? '' : 'FILE_KIND_DIRECTORY');
  static const FileKind FILE_KIND_SYMLINK =
      FileKind._(3, _omitEnumNames ? '' : 'FILE_KIND_SYMLINK');
  static const FileKind FILE_KIND_OTHER =
      FileKind._(4, _omitEnumNames ? '' : 'FILE_KIND_OTHER');

  static const $core.List<FileKind> values = <FileKind>[
    FILE_KIND_UNSPECIFIED,
    FILE_KIND_FILE,
    FILE_KIND_DIRECTORY,
    FILE_KIND_SYMLINK,
    FILE_KIND_OTHER,
  ];

  static final $core.List<FileKind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static FileKind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FileKind._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
