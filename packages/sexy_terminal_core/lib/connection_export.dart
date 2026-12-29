import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

const _version = 1;
const _maxExportLength = 8192;
const _rounds = 600000;
final _cipher = AesGcm.with256bits();
final _kdf = Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: _rounds,
  bits: 256,
);

class ExportedConnection {
  const ExportedConnection({
    required this.label,
    required this.host,
    required this.port,
    required this.username,
    required this.hostFingerprint,
    required this.privateKey,
  });

  final String label, host, username, hostFingerprint, privateKey;
  final int port;

  Map<String, Object> toJson() => {
    'label': label,
    'host': host,
    'port': port,
    'user': username,
    'fingerprint': hostFingerprint,
    'key': privateKey,
  };

  factory ExportedConnection.fromJson(Map<String, dynamic> data) {
    final label = data['label'];
    final host = data['host'];
    final port = data['port'];
    final user = data['user'];
    final fingerprint = data['fingerprint'];
    final key = data['key'];
    if (label is! String ||
        label.trim().isEmpty ||
        host is! String ||
        host.isEmpty ||
        host.startsWith('-') ||
        RegExp(r'[@\s]').hasMatch(host) ||
        port is! int ||
        port < 1 ||
        port > 65535 ||
        user is! String ||
        user.isEmpty ||
        RegExp(r'[@\s]').hasMatch(user) ||
        fingerprint is! String ||
        !RegExp(r'^SHA256:[A-Za-z0-9+/]{43}$').hasMatch(fingerprint) ||
        key is! String ||
        !key.startsWith('-----BEGIN OPENSSH PRIVATE KEY-----')) {
      throw const FormatException('Invalid SSH connection export.');
    }
    return ExportedConnection(
      label: label,
      host: host,
      port: port,
      username: user,
      hostFingerprint: fingerprint,
      privateKey: key,
    );
  }
}

Future<String> encryptConnectionExport(
  ExportedConnection connection,
  String passphrase,
) async {
  if (passphrase.runes.length < 12) {
    throw const FormatException('Use a passphrase of at least 12 characters.');
  }
  final random = Random.secure();
  final salt = Uint8List.fromList(
    List.generate(16, (_) => random.nextInt(256)),
  );
  final secret = await _kdf.deriveKeyFromPassword(
    password: passphrase,
    nonce: salt,
  );
  final box = await _cipher.encrypt(
    utf8.encode(jsonEncode(connection.toJson())),
    secretKey: secret,
  );
  return jsonEncode({
    'sexyTerminal': _version,
    'salt': base64Encode(salt),
    'box': base64Encode(box.concatenation()),
  });
}

Future<ExportedConnection> decryptConnectionExport(
  String encoded,
  String passphrase,
) async {
  if (encoded.length > _maxExportLength) {
    throw const FormatException('SSH connection export is too large.');
  }
  final data = jsonDecode(encoded);
  if (data is! Map ||
      data['sexyTerminal'] != _version ||
      data['salt'] is! String ||
      data['box'] is! String) {
    throw const FormatException('Unsupported SSH connection export.');
  }
  final salt = base64Decode(data['salt'] as String);
  if (salt.length != 16)
    throw const FormatException('Invalid SSH connection export.');
  final box = SecretBox.fromConcatenation(
    base64Decode(data['box'] as String),
    nonceLength: 12,
    macLength: 16,
  );
  final secret = await _kdf.deriveKeyFromPassword(
    password: passphrase,
    nonce: salt,
  );
  try {
    final clear = await _cipher.decrypt(box, secretKey: secret);
    return ExportedConnection.fromJson(
      jsonDecode(utf8.decode(clear)) as Map<String, dynamic>,
    );
  } on SecretBoxAuthenticationError {
    throw const FormatException('Incorrect passphrase or damaged export.');
  }
}
