import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sexy_terminal/entities/exported_connection.dart';
import 'package:sexy_terminal/utils/connection_export.dart';

import '../daemon/connection.dart';
import '../daemon/ssh_setup.dart' show quoteShell;
import 'system_ssh_transporter.dart';

class MobileAccessKey {
  const MobileAccessKey(this.label, this.publicKey);
  final String label, publicKey;

  Map<String, String> toJson() => {'label': label, 'publicKey': publicKey};
}

class MobileAccess {
  MobileAccess(this.profile, {File? storage}) : _storageOverride = storage;

  final File? _storageOverride;

  final ConnectionProfile profile;
  String get target => profile.remote ? profile.sshTarget : 'localhost';
  String get _scope => jsonEncode([target, profile.port]);

  Future<File> _storage() async {
    if (_storageOverride case final file?) return file;
    final root = await getApplicationSupportDirectory();
    return File('${root.path}/mobile_access_keys.json');
  }

  Future<Map<String, dynamic>> _read(File file) async {
    if (!await file.exists()) return {};
    return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  }

  Future<List<MobileAccessKey>> keys() async {
    final all = await _read(await _storage());
    return [
      for (final item in all[_scope] as List? ?? [])
        MobileAccessKey(item['label'] as String, item['publicKey'] as String),
    ];
  }

  static Future<void> _writes = Future.value();

  Future<void> _update(MobileAccessKey key, {required bool remove}) {
    final pending = _writes.then((_) async {
      final file = await _storage();
      final all = await _read(file);
      final records = List<dynamic>.of(all[_scope] as List? ?? []);
      records.removeWhere((entry) => entry['publicKey'] == key.publicKey);
      if (!remove) records.add(key.toJson());
      if (records.isEmpty) {
        all.remove(_scope);
      } else {
        all[_scope] = records;
      }
      await file.parent.create(recursive: true);
      final staging = await file.parent.createTemp('.mobile-access-');
      try {
        final temporary = await File('${staging.path}/keys.json')
            .writeAsString(jsonEncode(all), flush: true);
        await temporary.rename(file.path);
      } finally {
        await staging.delete(recursive: true);
      }
    });
    _writes = pending.catchError((Object _) {});
    return pending;
  }

  Future<({String host, String user, int port})> endpoint() async {
    if (target.startsWith('-') || RegExp(r'\s').hasMatch(target)) {
      throw const FormatException('Invalid SSH host.');
    }
    final result = await Process.run('ssh', [
      '-G',
      if (profile.port case final port?) ...['-p', '$port'],
      '--',
      target,
    ]).timeout(const Duration(seconds: 10));
    if (result.exitCode != 0)
      throw StateError('Could not resolve SSH host: ${result.stderr}');
    final fields = <String, String>{};
    for (final line in const LineSplitter().convert(result.stdout as String)) {
      final separator = line.indexOf(' ');
      if (separator != -1)
        fields[line.substring(0, separator)] = line.substring(separator + 1);
    }
    return (
      host: fields['hostname'] ?? profile.host,
      user: fields['user'] ?? profile.username,
      port: int.tryParse(fields['port'] ?? '') ?? 22,
    );
  }

  Future<({MobileAccessKey key, String encrypted})> export({
    required String device,
    required String host,
    required String username,
    required int port,
    required String passphrase,
  }) async {
    final resolved = await endpoint();
    if (username != resolved.user) {
      throw const FormatException(
        'Use the same SSH username as this desktop connection.',
      );
    }
    final transporter = SystemSSHTransporter(
      target,
      profile.port,
      compress: profile.compressSsh,
    );
    try {
      final fingerprint = await transporter.verifiedHostFingerprint();
      final identity = await _generateIdentity();
      final key = MobileAccessKey(device, identity.publicKey);
      final export = ExportedConnection.fromJson(
        ExportedConnection(
          label: profile.label,
          host: host,
          port: port,
          username: username,
          hostFingerprint: fingerprint,
          privateKey: identity.privateKey,
        ).toJson(),
      );
      final encrypted = await encryptConnectionExport(export, passphrase);
      // Keep a revocation record even if an interrupted SSH command installed the key.
      await _update(key, remove: false);
      await transporter.runVerifiedCommand(
        _authorizedKeysCommand(key, remove: false),
      );
      return (key: key, encrypted: encrypted);
    } finally {
      await transporter.close();
    }
  }

  Future<void> revoke(MobileAccessKey key) async {
    final transporter = SystemSSHTransporter(
      target,
      profile.port,
      compress: profile.compressSsh,
    );
    try {
      await transporter.runVerifiedCommand(
        _authorizedKeysCommand(key, remove: true),
      );
      await _update(key, remove: true);
    } finally {
      await transporter.close();
    }
  }
}

String _authorizedKeysCommand(MobileAccessKey key, {required bool remove}) {
  final mode = remove ? 'remove' : 'add';
  return "sh -c ${quoteShell(r'''
set -eu
umask 077
dir="$HOME/.ssh"
mkdir -p "$dir"
file="$dir/authorized_keys"
if [ -L "$file" ]; then
  printf '%s\n' 'The authorized_keys path is a symlink. Manage this key on the server.' >&2
  exit 1
fi
lock="$dir/.sexy-terminal-keys.lock"
mkdir "$lock" || { printf '%s\n' 'Another key update is running.' >&2; exit 1; }
tmp="$lock/authorized_keys"
trap 'rm -f "$tmp"; rmdir "$lock"' EXIT
if [ -f "$file" ]; then
  awk -v key="$1" '$2 != key' "$file" > "$tmp"
fi
if [ "$2" = add ]; then
  printf 'ssh-ed25519 %s sexy-terminal-device\n' "$1" >> "$tmp"
fi
mv -f "$tmp" "$file"
''')} sh ${quoteShell(key.publicKey)} $mode";
}

Future<({String publicKey, String privateKey})> _generateIdentity() async {
  final pair = await Ed25519().newKeyPair();
  final key = await pair.extract();
  final public = key.publicKey.bytes;
  final random = Random.secure();
  final checksum = random.nextInt(1 << 32);
  final publicBlob = _SshBytes()
    ..text('ssh-ed25519')
    ..blob(public);
  final privateBlob = _SshBytes()
    ..number(checksum)
    ..number(checksum)
    ..text('ssh-ed25519')
    ..blob(public)
    ..blob([...key.bytes, ...public])
    ..text('sexy-terminal-device');
  var padding = 1;
  while (privateBlob.length % 8 != 0) {
    privateBlob.raw([padding++]);
  }
  final wire = _SshBytes()
    ..raw(utf8.encode('openssh-key-v1\u0000'))
    ..text('none')
    ..text('none')
    ..blob([])
    ..number(1)
    ..blob(publicBlob.bytes)
    ..blob(privateBlob.bytes);
  final text = base64Encode(wire.bytes);
  final lines = RegExp(r'.{1,70}')
      .allMatches(text)
      .map((line) => line.group(0))
      .join('\n');
  return (
    publicKey: base64Encode(publicBlob.bytes),
    privateKey:
        '-----BEGIN OPENSSH PRIVATE KEY-----\n$lines\n-----END OPENSSH PRIVATE KEY-----\n',
  );
}

class _SshBytes {
  final _data = BytesBuilder();
  Uint8List get bytes => _data.toBytes();
  int get length => _data.length;
  void raw(List<int> data) => _data.add(data);
  void number(int value) =>
      raw((ByteData(4)..setUint32(0, value)).buffer.asUint8List());
  void blob(List<int> data) {
    number(data.length);
    raw(data);
  }

  void text(String value) => blob(utf8.encode(value));
}
