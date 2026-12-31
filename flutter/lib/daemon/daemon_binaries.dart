import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Version shared by the client and the daemon builds distributed with it.
const daemonVersion = '0.2.23';

Future<File?> findDaemonBuild(String name) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final relative = 'assets/daemon-binaries/$name';
  // The mobile application consumes the desktop package as a dependency.
  final asset = [
    relative,
    'packages/sexy_terminal/$relative',
  ].where(manifest.listAssets().contains).firstOrNull;
  if (asset != null) {
    final data = await rootBundle.load(asset);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final digest = sha256.convert(bytes);
    final support = await getApplicationSupportDirectory();
    final directory = await Directory(
      p.join(support.path, 'daemon-binaries', daemonVersion),
    ).create(recursive: true);
    final binary = File(p.join(directory.path, name));
    if (await _matches(binary, bytes.length, digest)) return binary;

    final staging = await directory.createTemp('.extract-');
    try {
      final temporary = await File(p.join(staging.path, '$name.part'))
          .writeAsBytes(bytes, flush: true);
      // Mobile only reads the bytes for SSH upload. It cannot spawn chmod.
      if (Platform.isLinux || Platform.isMacOS) {
        final result = await Process.run('/bin/chmod', ['700', temporary.path]);
        if (result.exitCode != 0) {
          throw FileSystemException(
            'Could not make the bundled daemon executable: ${result.stderr}',
            temporary.path,
          );
        }
      }
      try {
        return await temporary.rename(binary.path);
      } on FileSystemException {
        // Another app window or process may have extracted the same asset.
        if (await _matches(binary, bytes.length, digest)) return binary;
        rethrow;
      }
    } finally {
      await staging.delete(recursive: true);
    }
  }

  final executable = File(Platform.resolvedExecutable).parent;
  final locations = [
    '${executable.path}/daemon-binaries/$name',
    if (Platform.isMacOS)
      '${executable.parent.path}/Resources/daemon-binaries/$name',
  ];
  for (final start in [Directory.current, executable]) {
    var directory = start;
    while (true) {
      locations.add('${directory.path}/prebuild_binaries/sexy_terminald/$name');
      final parent = directory.parent;
      if (parent.path == directory.path) break;
      directory = parent;
    }
  }
  for (final path in locations) {
    final file = File(path);
    if (await file.exists()) return file;
  }
  return null;
}

Future<bool> _matches(File file, int length, Digest expected) async {
  try {
    return await file.length() == length &&
        await sha256.bind(file.openRead()).first == expected;
  } on PathNotFoundException {
    return false;
  }
}
