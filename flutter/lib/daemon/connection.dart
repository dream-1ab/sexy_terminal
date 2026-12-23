import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ffi' show Abi;

import 'package:grpc/grpc.dart';

import '../app_log.dart';
import 'generated/terminal.pbgrpc.dart';
import 'daemon_binaries.dart';
import 'ssh_setup.dart';

class ConnectionProfile {
  const ConnectionProfile(
    this.label,
    this.executable, {
    this.host = '',
    this.port = 22,
    this.compressSsh = true,
    this.forwards = const [],
  });

  final String label, executable, host;
  final int port;
  final bool compressSsh;
  final List<SshForward> forwards;
  bool get remote => host.isNotEmpty;
  SshSetup get _sshSetup => SshSetup(host, port, compress: compressSsh);

  Map<String, Object> toJson() => {
    'label': label,
    'executable': executable,
    'host': host,
    'port': port,
    'compressSsh': compressSsh,
    'forwards': forwards.map((rule) => rule.toJson()).toList(),
  };

  factory ConnectionProfile.fromJson(Map<String, dynamic> value) =>
      ConnectionProfile(
        value['label'] as String,
        value['executable'] as String,
        host: value['host'] as String,
        port: value['port'] as int,
        compressSsh: value['compressSsh'] as bool? ?? true,
        forwards: [
          for (final rule in value['forwards'] as List? ?? [])
            SshForward.fromJson(rule as Map<String, dynamic>),
        ],
      );

  Future<String> localExecutable() async {
    if (executable != 'sexy_terminald') return executable;
    final name = Platform.isWindows ? 'sexy_terminald.exe' : executable;
    final executableDirectory = File(Platform.resolvedExecutable).parent;
    final candidates = [
      '${executableDirectory.path}/$name',
      if (Platform.isMacOS)
        '${executableDirectory.parent.path}/Resources/$name',
    ];
    for (final root in [Directory.current, executableDirectory]) {
      var directory = root;
      while (true) {
        final crate = '${directory.path}/sexy_terminal_daemon/sexy_terminald';
        candidates.addAll([
          '$crate/target/debug/$name',
          '$crate/target/release/$name',
        ]);
        final parent = directory.parent;
        if (parent.path == directory.path) break;
        directory = parent;
      }
    }
    for (final directory
        in (Platform.environment['PATH'] ?? '')
            .split(Platform.isWindows ? ';' : ':')
            .where((value) => value.isNotEmpty)) {
      candidates.add('$directory/$name');
    }
    final build = switch (Abi.current()) {
      Abi.macosArm64 => 'sexy_terminald-macos-arm64',
      Abi.macosX64 => 'sexy_terminald-macos-x86_64',
      Abi.linuxArm64 => 'sexy_terminald-linux-aarch64',
      Abi.linuxX64 => 'sexy_terminald-linux-x86_64',
      Abi.windowsX64 => 'sexy_terminald-windows-x86_64.exe',
      _ => null,
    };
    if (build != null) {
      if (await findDaemonBuild(build) case final file?) return file.path;
    }
    for (final candidate in candidates) {
      if (await File(candidate).exists()) return candidate;
    }
    throw StateError(
      'Local daemon executable not found. Build it with cargo build in sexy_terminal_daemon/sexy_terminald or install $name on PATH.',
    );
  }

  Future<void> restartDaemon(void Function(String) progress) async {
    if (remote) {
      final setup = _sshSetup;
      final path = await setup.prepare(executable, progress);
      progress('Restarting daemon…');
      await setup.restartDaemon(path);
      return;
    }
    final path = await localExecutable();
    progress('Restarting daemon…');
    final result = await Process.run(path, [
      'daemon',
      'restart',
    ]).timeout(const Duration(seconds: 15));
    if (result.exitCode != 0) {
      final message = result.stderr.toString().trim();
      throw StateError(message.isEmpty ? 'Daemon restart failed.' : message);
    }
  }

  Future<Process> relay({String? localPath, String? remotePath}) async {
    if (!remote)
      return Process.start(localPath ?? await localExecutable(), ['relay']);
    final command = 'exec ${quoteShell(remotePath ?? executable)} relay';
    return _sshSetup.spawn('sh -c ${quoteShell(command)}');
  }
}

class DaemonConnection {
  DaemonConnection(this.profile);
  final ConnectionProfile profile;
  ServerSocket? _listener;
  ClientChannel? _channel;
  final _sockets = <Socket>{};
  final _processes = <Process>{};
  bool _closed = false;
  Process? _forwarding;
  late final TerminalDaemonClient client;
  String? relayError;
  String? _localPath, _remotePath;

  Future<SessionList> connect({
    bool startForwards = true,
    void Function(String)? onProgress,
    Future<bool> Function(String?)? confirmUpload,
  }) async {
    final setup = profile.remote ? profile._sshSetup : null;
    if (setup != null) {
      _remotePath = await setup.prepare(
        profile.executable,
        onProgress ?? (_) {},
        confirmUpload: confirmUpload,
      );
    }
    if (!profile.remote) {
      _localPath = await profile.localExecutable();
      await _ensureLocalDaemon(_localPath!);
    }
    final listener = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _listener = listener;
    listener.listen((socket) => unawaited(_forward(socket)));
    final channel = ClientChannel(
      '127.0.0.1',
      port: listener.port,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    _channel = channel;
    client = TerminalDaemonClient(channel);
    onProgress?.call('Checking daemon readiness…');
    try {
      await checkCompatibility();
    } on GrpcError catch (error) {
      if (setup == null ||
          (error.code != StatusCode.unavailable &&
              error.code != StatusCode.deadlineExceeded))
        rethrow;
      onProgress?.call('Starting the remote daemon…');
      await setup.startDaemon(_remotePath!);
      await checkCompatibility();
    }
    final listing = await list();
    if (startForwards) await startPortForwarding();
    return listing;
  }

  Future<void> startPortForwarding() async {
    if (_closed ||
        !profile.remote ||
        profile.forwards.isEmpty ||
        _forwarding != null) {
      return;
    }
    const readyLine = 'sexy_terminal_forwarding_ready';
    final process = await profile._sshSetup.spawn(
      "printf '%s\\n' '$readyLine'; exec cat >/dev/null",
      options: [
        '-o',
        'ExitOnForwardFailure=yes',
        '-o',
        'ControlPath=none',
        '-o',
        'StdinNull=no',
        for (final rule in profile.forwards) ...rule.arguments,
      ],
    );
    if (_closed) {
      process.kill();
      return;
    }
    _forwarding = process;
    final ready = Completer<void>();
    String? error;
    process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((line) {
          error = line;
          appLog(AppLogTag.workspace, 'SSH forwards ${profile.label}: $line');
        });
    process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((line) {
          if (line == readyLine && !ready.isCompleted) ready.complete();
        });
    unawaited(
      process.exitCode.then((code) {
        if (identical(_forwarding, process)) _forwarding = null;
        if (!ready.isCompleted) {
          ready.completeError(
            StateError(error ?? 'SSH forwarding exited ($code).'),
          );
        } else {
          appLog(
            AppLogTag.workspace,
            'SSH forwards ${profile.label} exited ($code)',
          );
        }
      }),
    );
    try {
      await ready.future.timeout(const Duration(seconds: 10));
      appLog(AppLogTag.workspace, 'SSH forwards active for ${profile.label}');
    } catch (_) {
      await stopPortForwarding();
      rethrow;
    }
  }

  Future<void> stopPortForwarding() async {
    final process = _forwarding;
    if (process == null) return;
    process.kill();
    await process.exitCode;
  }

  String get restartCommand =>
      '${quoteShell(_remotePath ?? _localPath ?? profile.executable)} daemon restart';

  Future<void> checkCompatibility() async {
    final status = await client.status(
      Empty(),
      options: CallOptions(timeout: const Duration(seconds: 8)),
    );
    if (status.version != daemonVersion) {
      final version = status.version.isEmpty
          ? 'an unknown version'
          : status.version;
      throw StateError(
        'The running daemon reports $version. Expected $daemonVersion. '
        'Restart it with $restartCommand, then reconnect.',
      );
    }
  }

  Future<void> _ensureLocalDaemon(String executable) async {
    try {
      final socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        9876,
        timeout: const Duration(milliseconds: 350),
      );
      socket.destroy();
      return;
    } on SocketException {
      // The launcher handles daemon startup and logs its readiness outcome.
    }
    final starter = await Process.start(executable, ['daemon', 'start']);
    final output = starter.stdout.drain<void>();
    final errors = starter.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .join();
    try {
      final code = await starter.exitCode.timeout(const Duration(seconds: 8));
      await output;
      final diagnostics = (await errors).trim();
      if (diagnostics.isNotEmpty) appLog(AppLogTag.workspace, diagnostics);
      if (code != 0) {
        // Another launcher may have started the daemon in the meantime.
        try {
          final socket = await Socket.connect(
            InternetAddress.loopbackIPv4,
            9876,
            timeout: const Duration(milliseconds: 350),
          );
          socket.destroy();
        } on SocketException {
          throw StateError(
            diagnostics.isEmpty
                ? 'Local daemon exited with code $code'
                : diagnostics,
          );
        }
      }
    } on TimeoutException {
      starter.kill();
      throw StateError('Local daemon startup timed out.');
    }
  }

  Future<SessionList> list() => client.list(
    Empty(),
    options: CallOptions(timeout: const Duration(seconds: 8)),
  );

  Future<void> _forward(Socket socket) async {
    _sockets.add(socket);
    Process? process;
    StreamSubscription<String>? logs;
    try {
      if (_closed) return;
      process = await profile.relay(
        localPath: _localPath,
        remotePath: _remotePath,
      );
      if (_closed) return;
      _processes.add(process);
      logs = process.stderr
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen((line) {
            relayError = line;
            appLog(AppLogTag.workspace, 'Relay ${profile.label}: $line');
          });
      final relay = process;
      Future<void> send() async {
        await relay.stdin.addStream(socket);
        await relay.stdin.close();
      }

      Future<void> receive() async {
        await socket.addStream(relay.stdout);
        await socket.flush();
      }

      // On a local half-close, keep reading the remote response until EOF.
      final sent = Completer<void>();
      unawaited(
        send().then(
          (_) {},
          onError: (Object error, StackTrace stack) {
            if (!sent.isCompleted) sent.completeError(error, stack);
          },
        ),
      );
      await Future.any([receive(), sent.future]);
    } catch (error) {
      relayError = error.toString();
      appLog(AppLogTag.error, 'Relay ${profile.label}: $error');
    } finally {
      socket.destroy();
      _sockets.remove(socket);
      if (process != null) {
        process.kill();
        _processes.remove(process);
      }
      await logs?.cancel();
    }
  }

  Future<void> close() async {
    _closed = true;
    await stopPortForwarding();
    await _listener?.close();
    for (final socket in _sockets) {
      socket.destroy();
    }
    for (final process in _processes) {
      process.kill();
    }
    await _channel?.terminate();
  }
}

class DaemonWorkspace {
  const DaemonWorkspace(this.connection, this.name, this.sessions);
  final DaemonConnection connection;
  final String name;
  final List<SessionInfo> sessions;
  String get id => jsonEncode([connection.profile.label, name]);
}
