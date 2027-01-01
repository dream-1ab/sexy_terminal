import 'dart:io';

enum TransportFailureKind {
  timeout,
  unavailable,
  hostKey,
  authentication,
  protocol,
  unsupported,
}

class TransportFailure implements Exception {
  const TransportFailure(this.kind, this.operation, this.diagnostics);

  final TransportFailureKind kind;
  final String operation;
  final String diagnostics;

  @override
  String toString() => '$operation: $diagnostics';
}

/// A full-duplex command channel. Only stdout carries protocol bytes.
abstract interface class TransportChannel {
  Stream<List<int>> get stdout;
  Stream<List<int>> get stderr;
  Future<int> get exitCode;
  Future<void> send(Stream<List<int>> bytes);
  Future<void> finishInput();
  void abort();
}

abstract interface class ITransporter {
  Future<void> connect();
  Future<void> close();
}

class SshForward {
  const SshForward(this.remote, this.listenPort, this.host, this.port)
    : dynamicProxy = false;
  const SshForward.dynamic(this.listenPort)
    : remote = false,
      host = '',
      port = 0,
      dynamicProxy = true;

  final bool remote, dynamicProxy;
  final int listenPort, port;
  final String host;

  Map<String, Object> toJson() => {
    'remote': remote,
    if (dynamicProxy) 'dynamic': true,
    'listenPort': listenPort,
    'host': host,
    'port': port,
  };

  factory SshForward.fromJson(Map<String, dynamic> value) =>
      value['dynamic'] == true
      ? SshForward.dynamic(value['listenPort'] as int)
      : SshForward(
          value['remote'] as bool,
          value['listenPort'] as int,
          value['host'] as String,
          value['port'] as int,
        );
}

/// Lifetime of a group of SSH forwards. Closing the handle releases its listeners.
abstract interface class SshForwarding {
  Future<void> get ready;
  Future<int> get exitCode;
  String get diagnostics;
  void abort();
}

abstract interface class ISSHTransporter implements ITransporter {
  Future<TransportChannel> openCommand(String command);
  Future<void> uploadFile(
    String sourcePath,
    String remotePath, {
    bool remoteWindows = false,
  });
  Future<SshForwarding> openForwarding(
    List<SshForward> rules, {
    required bool remoteWindows,
  });
}

class ProcessTransportChannel implements TransportChannel {
  ProcessTransportChannel(this._process);

  final Process _process;

  @override
  Stream<List<int>> get stdout => _process.stdout;
  @override
  Stream<List<int>> get stderr => _process.stderr;
  @override
  Future<int> get exitCode => _process.exitCode;
  @override
  Future<void> send(Stream<List<int>> bytes) => _process.stdin.addStream(bytes);
  @override
  Future<void> finishInput() async {
    await _process.stdin.close();
  }

  @override
  void abort() {
    _process.kill();
  }
}
