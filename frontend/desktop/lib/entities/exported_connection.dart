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
