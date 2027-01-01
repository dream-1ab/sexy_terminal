import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:sexy_terminal/transport/transporter.dart';

class SystemSSHTransporter implements ISSHTransporter {
  SystemSSHTransporter(this.target, this.port, {required this.compress});

  final String target;
  final int? port;
  final bool compress;
  final _processes = <Process>{};
  bool _closed = false;

  Future<TransportChannel> _spawn(
    String command, {
    List<String> options = const [],
  }) async {
    if (_closed) throw StateError('SSH transporter is closed.');
    if (target.isEmpty ||
        target.startsWith('-') ||
        target.contains(RegExp(r'\s'))) {
      throw ArgumentError('Enter an SSH host alias or user@host');
    }
    return _start('ssh', [
      '-T',
      '-o',
      compress ? 'Compression=yes' : 'Compression=no',
      '-o',
      'BatchMode=yes',
      '-o',
      'ConnectTimeout=5',
      if (port case final number?) ...['-p', '$number'],
      ...options,
      '--',
      target,
      command,
    ]);
  }

  Future<TransportChannel> _copy(String sourcePath, String destination) {
    // Modern OpenSSH scp uses SFTP, so bytes travel independently of the shell.
    final endpoint = target.contains(':') && !target.contains('[')
        ? target.replaceFirstMapped(
            RegExp(r'(^|@)([^@]+)$'),
            (match) => '${match[1]}[${match[2]}]',
          )
        : target;
    return _start('scp', [
      '-B',
      '-o',
      'BatchMode=yes',
      '-o',
      'ConnectTimeout=5',
      '-o',
      compress ? 'Compression=yes' : 'Compression=no',
      if (port case final number?) ...['-P', '$number'],
      '--',
      sourcePath,
      '$endpoint:$destination',
    ]);
  }

  @override
  Future<void> uploadFile(
    String sourcePath,
    String remotePath, {
    bool remoteWindows = false,
  }) async {
    try {
      await _finishCopy(await _copy(sourcePath, remotePath));
    } on TransportFailure catch (firstError) {
      if (!remoteWindows || firstError.kind != TransportFailureKind.protocol)
        rethrow;
      try {
        final batch =
            'put "${_batchPath(sourcePath)}" "${_batchPath(remotePath)}"\n';
        await _finishCopy(
          await _start('sftp', [
            '-b',
            '-',
            '-s',
            r"& (Get-Item -LiteralPath ('C:/Program Files/OpenSSH/sftp-server.exe'), ('C:/Windows/System32/OpenSSH/sftp-server.exe') -ErrorAction SilentlyContinue | Select-Object -First 1).FullName",
            '-o',
            'BatchMode=yes',
            '-o',
            'ConnectTimeout=5',
            '-o',
            compress ? 'Compression=yes' : 'Compression=no',
            if (port case final number?) ...['-P', '$number'],
            '--',
            target,
          ]),
          batch: batch,
        );
      } catch (secondError) {
        throw TransportFailure(
          TransportFailureKind.protocol,
          'SFTP upload',
          '$firstError\nDirect Windows SFTP: $secondError',
        );
      }
    }
  }

  String _batchPath(String path) {
    if (path.contains('\n') || path.contains('\r')) {
      throw ArgumentError('SFTP paths cannot contain line breaks.');
    }
    return path.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  }

  Future<void> _finishCopy(TransportChannel channel, {String? batch}) async {
    final diagnostics = StringBuffer();
    try {
      Future<Object?> sendBatch() async {
        if (batch != null) {
          await channel.send(Stream.value(utf8.encode(batch)));
          await channel.finishInput();
        }
        return null;
      }

      final results = await Future.wait<Object?>([
        channel.exitCode,
        sendBatch(),
        channel.stdout.drain<Object?>(),
        channel.stderr
            .transform(const Utf8Decoder(allowMalformed: true))
            .forEach(diagnostics.write)
            .then<Object?>((_) => null),
      ]).timeout(const Duration(seconds: 120));
      final code = results.first;
      if (code != 0) {
        throw TransportFailure(
          TransportFailureKind.protocol,
          'SFTP upload',
          diagnostics.isEmpty
              ? 'scp exited with code $code.'
              : diagnostics.toString().trim(),
        );
      }
    } on TimeoutException {
      throw TransportFailure(
        TransportFailureKind.timeout,
        'SFTP upload',
        [
          'Timed out after 120 seconds.',
          diagnostics.toString().trim(),
        ].where((line) => line.isNotEmpty).join('\n'),
      );
    } finally {
      channel.abort();
    }
  }

  @override
  Future<SshForwarding> openForwarding(
    List<SshForward> rules, {
    required bool remoteWindows,
  }) async {
    const marker = 'sexy_terminal_forwarding_ready';
    const script =
        "[Console]::WriteLine('$marker'); [Console]::In.ReadToEnd() | Out-Null";
    final encoded = base64Encode([
      for (final unit in script.codeUnits) ...[unit & 255, unit >> 8],
    ]);
    final channel = await _spawn(
      remoteWindows
          ? 'powershell.exe -NoLogo -NoProfile -NonInteractive -EncodedCommand $encoded'
          : "printf '%s\\n' '$marker'; exec cat >/dev/null",
      options: [
        '-o',
        'ExitOnForwardFailure=yes',
        '-o',
        'ControlPath=none',
        '-o',
        'StdinNull=no',
        '-o',
        'ServerAliveInterval=15',
        '-o',
        'ServerAliveCountMax=3',
        for (final rule in rules) ...[
          rule.dynamicProxy
              ? '-D'
              : rule.remote
              ? '-R'
              : '-L',
          if (rule.dynamicProxy)
            '127.0.0.1:${rule.listenPort}'
          else
            '127.0.0.1:${rule.listenPort}:${rule.host.contains(':') ? '[${rule.host}]' : rule.host}:${rule.port}',
        ],
      ],
    );
    return _SystemForwarding(channel, marker);
  }

  Future<TransportChannel> _start(String executable, List<String> args) async {
    if (_closed) throw StateError('SSH transporter is closed.');
    final process = await Process.start(executable, args);
    if (_closed) {
      process.kill();
      throw StateError('SSH transporter is closed.');
    }
    _processes.add(process);
    unawaited(
      process.exitCode.then((_) {
        _processes.remove(process);
      }),
    );
    return ProcessTransportChannel(process);
  }

  @override
  Future<TransportChannel> openCommand(String command) => _spawn(command);

  Future<String> verifiedHostFingerprint() async {
    final diagnostics = await _runChecked(
      'echo sexy_terminal_ssh_ready',
      options: [..._verifyOptions, '-v'],
    );
    final fingerprint = RegExp(
      r'Server host key: \S+ (SHA256:[A-Za-z0-9+/]{43})',
    ).firstMatch(diagnostics)?.group(1);
    if (fingerprint == null) {
      throw const TransportFailure(
        TransportFailureKind.hostKey,
        'Verify SSH host',
        'OpenSSH did not report a supported host key fingerprint.',
      );
    }
    return fingerprint;
  }

  static const _verifyOptions = [
    '-o',
    'StrictHostKeyChecking=yes',
    '-o',
    'ControlPath=none',
    '-o',
    'HostKeyAlgorithms=ssh-ed25519,ecdsa-sha2-nistp256,ecdsa-sha2-nistp384,ecdsa-sha2-nistp521,rsa-sha2-512,rsa-sha2-256',
  ];

  Future<void> runVerifiedCommand(String command) async {
    await _runChecked(command, options: _verifyOptions);
  }

  @override
  Future<void> connect() async {
    await _runChecked('echo sexy_terminal_ssh_ready');
  }

  Future<String> _runChecked(
    String command, {
    List<String> options = const [],
  }) async {
    final channel = await _spawn(command, options: options);
    final stderr = channel.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .join();
    final stdout = channel.stdout.drain<void>();
    try {
      await channel.finishInput();
      final code = await channel.exitCode.timeout(const Duration(seconds: 15));
      await stdout;
      final diagnostic = await stderr;
      if (code != 0) {
        throw TransportFailure(
          TransportFailureKind.unavailable,
          'SSH command',
          diagnostic.trim().isEmpty
              ? 'SSH exited with code $code.'
              : diagnostic.trim(),
        );
      }
      return diagnostic;
    } on TimeoutException {
      throw const TransportFailure(
        TransportFailureKind.timeout,
        'SSH command',
        'Timed out after 15 seconds.',
      );
    } finally {
      channel.abort();
    }
  }

  @override
  Future<void> close() async {
    _closed = true;
    for (final process in _processes.toList()) {
      process.kill();
    }
  }
}

class _SystemForwarding implements SshForwarding {
  _SystemForwarding(this._channel, String marker) {
    final output = _channel.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .forEach((line) {
          if (line == marker && !_ready.isCompleted) _ready.complete();
        });
    final errors = _channel.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .forEach((line) {
          if (_diagnostics.length == 20) _diagnostics.removeAt(0);
          _diagnostics.add(line);
        });
    exitCode = _channel.exitCode.then((code) async {
      await Future.wait([output, errors]);
      if (!_ready.isCompleted) {
        _ready.completeError(
          TransportFailure(
            TransportFailureKind.protocol,
            'SSH forwarding',
            diagnostics.isEmpty ? 'SSH exited with code $code.' : diagnostics,
          ),
        );
      }
      return code;
    });
    ready = _ready.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        throw TransportFailure(
          TransportFailureKind.timeout,
          'SSH forwarding',
          diagnostics.isEmpty ? 'Timed out after 10 seconds.' : diagnostics,
        );
      },
    );
    // The caller may close the handle before awaiting readiness.
    unawaited(ready.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
  }

  final TransportChannel _channel;
  final _ready = Completer<void>();
  final _diagnostics = <String>[];

  @override
  late final Future<void> ready;
  @override
  late final Future<int> exitCode;
  @override
  String get diagnostics => _diagnostics.join('\n');
  @override
  void abort() => _channel.abort();
}
