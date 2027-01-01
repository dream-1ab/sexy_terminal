import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sexy_terminal/daemon/daemon_binaries.dart';
import 'package:sexy_terminal/daemon/ssh_setup.dart';
import 'package:sexy_terminal/transport/transporter.dart';

class _Ssh extends Fake implements ISSHTransporter {
  _Ssh(this.run);
  final Future<TransportChannel> Function(String) run;

  @override
  Future<TransportChannel> openCommand(String command) => run(command);
}

class _Output extends Fake implements TransportChannel {
  _Output(this.text);
  final String text;

  @override
  Stream<List<int>> get stdout => Stream.value(utf8.encode(text));
  @override
  Stream<List<int>> get stderr => const Stream.empty();
  @override
  Future<int> get exitCode async => 0;
  @override
  Future<void> finishInput() async {}
  @override
  void abort() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String daemonVersion;
  setUp(() async => daemonVersion = await loadDaemonVersion());

  test('Unix SSH finds a versioned install in XDG_DATA_HOME', () async {
    final root = await Directory.systemTemp.createTemp('daemon-lookup-');
    addTearDown(() => root.delete(recursive: true));
    final data = "${root.path}/user's data";
    final file = File('$data/sexy_terminald/bin/$daemonVersion/sexy_terminald');
    await file.parent.create(recursive: true);
    await file.writeAsString(
      '#!/bin/sh\necho "sexy_terminald $daemonVersion"\n',
    );
    expect((await Process.run('chmod', ['700', file.path])).exitCode, 0);
    final ssh = _Ssh(
      (command) async => ProcessTransportChannel(
        await Process.start(
          '/bin/sh',
          ['-c', command],
          environment: {'HOME': root.path, 'XDG_DATA_HOME': data},
        ),
      ),
    );
    final setup = SshSetup('host', null, compress: false, transporter: ssh);
    final result = await setup.prepare('sexy_terminald', (_) {});
    expect(result, (path: file.path, uploaded: false));
  }, skip: Platform.isWindows);

  test('Windows probe, start and relay share the managed version and keep PowerShell statements separate', () async {
    final path =
        "C:\\Users\\O'Brien\\sexy_terminald\\bin\\$daemonVersion\\sexy_terminald.exe";
    final scripts = <String>[];
    final ssh = _Ssh((command) async {
      if (command.startsWith('echo ')) return _Output('Windows_NT\n');
      final bytes = base64Decode(command.split(' ').last);
      final script = String.fromCharCodes([
        for (var i = 0; i < bytes.length; i += 2)
          bytes[i] | (bytes[i + 1] << 8),
      ]);
      scripts.add(script);
      return _Output(
        'SEXY_DAEMON_PATH=$path\r\nSEXY_DAEMON_VERSION=sexy_terminald $daemonVersion\r\n',
      );
    });
    final setup = SshSetup('host', null, compress: false, transporter: ssh);
    final result = await setup.prepare('sexy_terminald', (_) {});
    expect(result, (path: path, uploaded: false));
    await setup.startDaemon(result.path);
    (await setup.relay(result.path)).abort();
    expect(
      scripts.first,
      contains('\\sexy_terminald\\bin\\$daemonVersion\\sexy_terminald.exe'),
    );
    for (final (index, arg) in ['daemon start', 'relay'].indexed) {
      final script = scripts[index + 1];
      expect(script, contains("O''Brien"));
      expect(script, contains("\$info.Arguments = '$arg'\n\$process = "));
    }
  });
}
