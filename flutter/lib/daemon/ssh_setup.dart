import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../app_log.dart';
import 'daemon_binaries.dart';

String quoteShell(String value) => "'${value.replaceAll("'", "'\"'\"'")}'";

class SshForward {
  const SshForward(this.remote, this.listenPort, this.host, this.port);

  final bool remote;
  final int listenPort, port;
  final String host;

  Map<String, Object> toJson() => {
    'remote': remote,
    'listenPort': listenPort,
    'host': host,
    'port': port,
  };

  factory SshForward.fromJson(Map<String, dynamic> value) => SshForward(
    value['remote'] as bool,
    value['listenPort'] as int,
    value['host'] as String,
    value['port'] as int,
  );

  List<String> get arguments {
    final destination = host.contains(':') ? '[$host]' : host;
    return [remote ? '-R' : '-L', '127.0.0.1:$listenPort:$destination:$port'];
  }
}

class SshSetup {
  SshSetup(this.host, this.port, {required this.compress});

  final String host;
  final int port;
  final bool compress;

  Future<Process> spawn(String command, {List<String> options = const []}) {
    if (host.isEmpty || host.startsWith('-') || host.contains(RegExp(r'\s'))) {
      throw ArgumentError('Enter an SSH host alias or user@host');
    }
    return Process.start('ssh', [
      '-T',
      '-o',
      compress ? 'Compression=yes' : 'Compression=no',
      '-o',
      'BatchMode=yes',
      '-o',
      'ConnectTimeout=5',
      '-p',
      '$port',
      ...options,
      '--',
      host,
      command,
    ]);
  }

  Future<({String path, bool uploaded})> prepare(
    String executable,
    void Function(String) progress, {
    Future<bool> Function(String?)? confirmUpload,
  }) async {
    progress('Checking the remote daemon…');
    final custom = executable == 'sexy_terminald' || executable.isEmpty
        ? ''
        : quoteShell(executable);
    final probe = await _run(
      'sh -c ${quoteShell(r'''
managed="$HOME/.local/share/sexy_terminald/bin/sexy_terminald"
candidate=$1
case "$candidate" in '~/'*) candidate="$HOME/${candidate#??}";; esac
expected=$2
found=
version=
for executable in "$candidate" "$managed" sexy_terminald; do
  [ -n "$executable" ] || continue
  executable=$(command -v "$executable") || continue
  reported=$("$executable" --version 2>/dev/null) || reported=
  if [ -z "$found" ]; then found="$executable"; version="$reported"; fi
  if [ "$reported" = "$expected" ]; then
    found="$executable"
    version="$reported"
    break
  fi
done
printf 'SEXY_DAEMON_PATH=%s\n' "$found"
printf 'SEXY_DAEMON_VERSION=%s\n' "$version"
printf 'SEXY_DAEMON_OS=%s\n' "$(uname -s)"
printf 'SEXY_DAEMON_ARCH=%s\n' "$(uname -m)"
''')} sh ${custom.isEmpty ? "''" : custom} ${quoteShell("sexy_terminald $daemonVersion")}',
    );
    String? field(String key) => const LineSplitter()
        .convert(probe)
        .where((line) => line.startsWith('$key='))
        .lastOrNull
        ?.substring(key.length + 1);
    var path = field('SEXY_DAEMON_PATH');
    if (path == null)
      throw StateError('The remote daemon check returned no result.');
    final reported = field('SEXY_DAEMON_VERSION');
    final needsUpload =
        path.isEmpty || reported != 'sexy_terminald $daemonVersion';
    if (needsUpload) {
      final arch = field('SEXY_DAEMON_ARCH');
      if (field('SEXY_DAEMON_OS') != 'Linux' ||
          (arch != 'x86_64' && arch != 'aarch64')) {
        throw UnsupportedError(
          'Automatic daemon upload supports Linux x86-64 and ARM64.',
        );
      }
      final build = await findDaemonBuild('sexy_terminald-linux-$arch');
      if (build == null) {
        throw StateError(
          'Linux daemon build missing. Run flutter/tool/build_daemon.sh.',
        );
      }
      final installed = path.isEmpty
          ? null
          : (reported?.isNotEmpty == true ? reported : 'unknown version');
      if (confirmUpload == null) {
        throw StateError(
          'A compatible remote daemon is required. Use Connect in the connection settings to approve the upload.',
        );
      }
      if (!await confirmUpload(installed))
        throw StateError('Daemon upload cancelled.');
      progress('Uploading the Linux daemon…');
      final size = await build.length();
      final result = await _run(
        'sh -c ${quoteShell(r'''
set -eu
umask 077
dir="$HOME/.local/share/sexy_terminald/bin"
mkdir -p "$dir"
tmp=$(mktemp "$dir/.sexy_terminald.XXXXXXXX.part")
trap 'rm -f "$tmp"' EXIT
cat > "$tmp"
[ "$(wc -c < "$tmp")" -eq "$1" ]
chmod 700 "$tmp"
[ "$("$tmp" --version)" = "$2" ]
mv -f "$tmp" "$dir/sexy_terminald"
printf 'SEXY_DAEMON_PATH=%s\n' "$dir/sexy_terminald"
''')} sh $size ${quoteShell('sexy_terminald $daemonVersion')}',
        upload: build,
      );
      path = const LineSplitter()
          .convert(result)
          .where((line) => line.startsWith('SEXY_DAEMON_PATH='))
          .lastOrNull
          ?.substring('SEXY_DAEMON_PATH='.length);
      if (path == null || path.isEmpty)
        throw StateError('Upload returned no executable path.');
    }
    return (path: path, uploaded: needsUpload);
  }

  Future<void> startDaemon(String path) async {
    await _run('sh -c ${quoteShell('exec ${quoteShell(path)} daemon start')}');
  }

  Future<void> restartDaemon(String path) async {
    await _run(
      'sh -c ${quoteShell('exec ${quoteShell(path)} daemon restart')}',
    );
  }

  Future<String> _run(String command, {File? upload}) async {
    final process = await spawn(command);
    final stdout = process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .join();
    final stderr = process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .join();
    Future<String> run() async {
      if (upload != null) await process.stdin.addStream(upload.openRead());
      await process.stdin.close();
      final code = await process.exitCode;
      final diagnostics = (await stderr).trim();
      if (diagnostics.isNotEmpty)
        appLog(AppLogTag.workspace, 'SSH setup: $diagnostics');
      if (code != 0) {
        throw StateError(
          diagnostics.isEmpty
              ? 'SSH setup exited with code $code.'
              : diagnostics,
        );
      }
      return stdout;
    }

    try {
      return await run().timeout(Duration(seconds: upload == null ? 15 : 120));
    } finally {
      process.kill();
    }
  }
}
