import 'dart:async';

import 'package:sexy_terminal/transport/transporter.dart';

import 'bridge/api/ssh.dart' as native;
import 'bridge/api/forwarding.dart' as forwarding;

class InAppSSHTransporter implements ISSHTransporter {
  InAppSSHTransporter({
    required this.host,
    this.port = 22,
    required this.user,
    this.hostFingerprint,
    this.loadHostFingerprint,
    required this.loadPrivateKey,
  });

  final String host;
  final int port;
  final String user;
  final String? hostFingerprint;
  final Future<String> Function()? loadHostFingerprint;
  final Future<({String key, String? passphrase})> Function() loadPrivateKey;

  native.SshSession? _session;
  Future<void>? _connecting;
  bool _closed = false;
  final _channels = <_InAppChannel>{};
  final _forwards = <_InAppForwarding>{};

  @override
  Future<void> connect() async {
    if (_closed) throw StateError('SSH transporter is closed.');
    final pending = _connecting ??= _connect();
    try {
      await pending;
    } finally {
      if (identical(_connecting, pending)) _connecting = null;
    }
  }

  Future<void> _connect() async {
    if (_session case final previous?) {
      if (await previous.isConnected()) return;
      if (_closed) throw StateError('SSH transporter is closed.');
      _session = null;
      await previous.close();
      previous.dispose();
    }

    final identity = await loadPrivateKey();
    final fingerprint = await loadHostFingerprint?.call() ?? hostFingerprint;
    if (fingerprint == null || fingerprint.isEmpty) {
      throw const TransportFailure(
        TransportFailureKind.hostKey,
        'SSH handshake',
        'A trusted host fingerprint is required.',
      );
    }
    final session = await _translate(
      () => native.connectSsh(
        host: host,
        port: port,
        user: user,
        privateKey: identity.key,
        passphrase: identity.passphrase,
        hostFingerprint: fingerprint,
      ),
    );
    if (_closed) {
      await session.close();
      session.dispose();
      throw StateError('SSH transporter is closed.');
    }
    _session = session;
  }

  @override
  Future<TransportChannel> openCommand(String command) async {
    await connect();
    final session = _session;
    if (session == null) throw StateError('SSH transporter is closed.');
    final channel = await _translate(
      () => session.openCommand(command: command),
    );
    if (_closed) {
      await channel.close();
      channel.dispose();
      throw StateError('SSH transporter is closed.');
    }
    final result = _InAppChannel(channel, _channels.remove);
    _channels.add(result);
    return result;
  }

  @override
  Future<void> uploadFile(
    String sourcePath,
    String remotePath, {
    bool remoteWindows = false,
  }) async {
    throw const TransportFailure(
      TransportFailureKind.unsupported,
      'SFTP upload',
      'This SSH backend does not provide SFTP uploads.',
    );
  }

  @override
  Future<SshForwarding> openForwarding(
    List<SshForward> rules, {
    required bool remoteWindows,
  }) async {
    await connect();
    final session = _session;
    if (session == null) throw StateError('SSH transporter is closed.');
    final handle = await _translate(
      () => session.openForwarding(
        rules: [
          for (final rule in rules)
            forwarding.ForwardRule(
              direction: rule.dynamicProxy
                  ? forwarding.ForwardDirection.dynamic_
                  : rule.remote
                  ? forwarding.ForwardDirection.remote
                  : forwarding.ForwardDirection.local,
              listenPort: rule.listenPort,
              host: rule.host,
              port: rule.port,
            ),
        ],
      ),
    );
    if (_closed) {
      await handle.close();
      handle.dispose();
      throw StateError('SSH transporter is closed.');
    }
    final result = _InAppForwarding(handle, _forwards.remove);
    _forwards.add(result);
    return result;
  }

  @override
  Future<void> close() async {
    _closed = true;
    final session = _session;
    _session = null;
    for (final rule in _forwards.toList()) {
      rule.abort();
      await rule.exitCode;
    }
    await Future.wait(_channels.toList().map((channel) => channel.shutdown()));
    if (session != null) {
      await session.close();
      session.dispose();
    }
  }
}

Future<T> _translate<T>(Future<T> Function() operation) async {
  try {
    return await operation();
  } on native.SshError catch (error) {
    throw TransportFailure(
      TransportFailureKind.values.byName(error.kind.name),
      error.operation,
      error.diagnostics,
    );
  }
}

class _InAppForwarding implements SshForwarding {
  _InAppForwarding(this._handle, this._onClose) {
    _timer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_check()),
    );
  }

  final forwarding.Forwarding _handle;
  final void Function(_InAppForwarding) _onClose;
  final _exit = Completer<int>();
  late final Timer _timer;
  Future<void>? _checking;
  bool _closed = false;

  @override
  String diagnostics = '';

  @override
  Future<void> get ready async {}

  @override
  Future<int> get exitCode => _exit.future;

  Future<void> _check() async {
    if (_closed || _checking != null) return;
    final check = _probe();
    _checking = check;
    await check;
    _checking = null;
    if (diagnostics.isNotEmpty) abort();
  }

  Future<void> _probe() async {
    try {
      if (!await _handle.isActive())
        diagnostics = 'SSH forwarding listener closed.';
    } catch (error) {
      diagnostics = '$error';
    }
  }

  @override
  void abort() {
    if (_closed) return;
    _closed = true;
    _timer.cancel();
    unawaited(_close());
  }

  Future<void> _close() async {
    try {
      await _checking;
      await _handle.close();
    } catch (error) {
      diagnostics = '$error';
    } finally {
      _handle.dispose();
      _onClose(this);
      _exit.complete(diagnostics.isEmpty ? 0 : 1);
    }
  }
}

class _InAppChannel implements TransportChannel {
  _InAppChannel(this._command, this._onClosed) {
    _stdout = StreamController<List<int>>(
      onListen: () => unawaited(_read()),
      onPause: () => _resume ??= Completer<void>(),
      onResume: _resumeOutput,
      onCancel: _resumeOutput,
    );
  }

  final native.SshCommand _command;
  final void Function(_InAppChannel) _onClosed;
  late final StreamController<List<int>> _stdout;
  final _stderr = StreamController<List<int>>.broadcast();
  final _exit = Completer<int>();
  Completer<void>? _resume;
  Future<void>? _closing;
  bool _disposed = false;

  @override
  Stream<List<int>> get stdout => _stdout.stream;
  @override
  Stream<List<int>> get stderr => _stderr.stream;
  @override
  Future<int> get exitCode => _exit.future;

  void _resumeOutput() {
    _resume?.complete();
    _resume = null;
  }

  Future<void> _read() async {
    var code = 255;
    try {
      while (_closing == null) {
        await _resume?.future;
        if (_closing != null) break;
        final event = await _command.read();
        if (_closing != null) break;
        switch (event.kind) {
          case native.SshEventKind.stdout:
            _stdout.add(event.bytes);
          case native.SshEventKind.stderr:
            _stderr.add(event.bytes);
          case native.SshEventKind.exit:
            code = event.code;
          case native.SshEventKind.closed:
            return;
        }
      }
    } catch (error, stack) {
      if (_closing == null) _stdout.addError(error, stack);
    } finally {
      await shutdown(code);
    }
  }

  @override
  Future<void> send(Stream<List<int>> bytes) async {
    await for (final chunk in bytes) {
      await _translate(() => _command.write(bytes: chunk));
    }
  }

  @override
  Future<void> finishInput() => _translate(_command.finishInput);

  @override
  void abort() => unawaited(shutdown());

  Future<void> shutdown([int code = 255]) => _closing ??= _shutdown(code);

  Future<void> _shutdown(int code) async {
    _resumeOutput();
    try {
      await _command.close();
    } finally {
      if (!_disposed) {
        _disposed = true;
        _command.dispose();
      }
      _exit.complete(code);
      unawaited(_stdout.close());
      unawaited(_stderr.close());
      _onClosed(this);
    }
  }
}
