import 'dart:io';

/// Version shared by the client and the daemon builds distributed with it.
const daemonVersion = '0.2.0';

Future<File?> findDaemonBuild(String name) async {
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
