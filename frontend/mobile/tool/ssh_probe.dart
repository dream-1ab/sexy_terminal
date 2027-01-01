import 'dart:convert';
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';

import '../lib/transport/bridge/frb_generated.dart';
import '../lib/transport/in_app_ssh_transporter.dart';

Future<void> main(List<String> args) async {
  if (args.length != 6) {
    stderr.writeln(
      'Usage: ssh_probe.dart LIBRARY HOST PORT USER KEY_FILE HOST_FINGERPRINT',
    );
    exitCode = 64;
    return;
  }
  await RustLib.init(externalLibrary: ExternalLibrary.open(args[0]));
  final transport = InAppSSHTransporter(
    host: args[1],
    port: int.parse(args[2]),
    user: args[3],
    hostFingerprint: args[5],
    loadPrivateKey: () async =>
        (key: await File(args[4]).readAsString(), passphrase: null),
  );
  try {
    await transport.connect();
    final channel = await transport.openCommand(
      'cat; printf probe-stderr >&2; exit 7',
    );
    final errors = channel.stderr.transform(const Utf8Decoder()).join();
    final output = channel.stdout.expand((chunk) => chunk).toList();
    const sent = [0, 10, 255, 13, 42];
    await channel.send(Stream.value(sent));
    await channel.finishInput();
    final code = await channel.exitCode.timeout(const Duration(seconds: 15));
    if ((await output).join(',') != sent.join(',') ||
        await errors != 'probe-stderr' ||
        code != 7) {
      throw StateError(
        'SSH channel failed the byte, stderr, or exit-status check.',
      );
    }
    stdout.writeln(
      'SSH connected. Binary stdin/stdout, stderr and exit status verified.',
    );
  } finally {
    await transport.close();
    RustLib.dispose();
  }
}
