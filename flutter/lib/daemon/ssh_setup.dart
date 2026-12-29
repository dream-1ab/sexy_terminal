import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../app_log.dart';
import 'daemon_binaries.dart';

String quoteShell(String value) => "'${value.replaceAll("'", "'\"'\"'")}'";

String _psLiteral(String value) => "'${value.replaceAll("'", "''")}'";

String _powerShell(String script) {
  final encoded = base64Encode([
    for (final unit in script.codeUnits) ...[unit & 255, unit >> 8],
  ]);
  return 'powershell.exe -NoLogo -NoProfile -NonInteractive -EncodedCommand $encoded';
}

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

enum DaemonIssue {
  sshTimeout,
  sshFailed,
  missing,
  versionMismatch,
  unresponsive,
  runningVersionMismatch,
}

class DaemonConnectionIssue implements Exception {
  const DaemonConnectionIssue(this.kind, this.message);
  final DaemonIssue kind;
  final String message;

  @override
  String toString() => message;
}

class SshSetup {
  SshSetup(this.host, this.port, {required this.compress});

  final String host;
  final int? port;
  final bool compress;
  bool windows = false;

  String get forwardingCommand => windows
      ? _powerShell(
          "[Console]::WriteLine('sexy_terminal_forwarding_ready'); "
          '[Console]::In.ReadToEnd() | Out-Null',
        )
      : "printf '%s\\n' 'sexy_terminal_forwarding_ready'; exec cat >/dev/null";

  Future<Process> relay(String path) => spawn(
    windows
        ? _windowsDaemonCommand(path, 'relay')
        : 'sh -c ${quoteShell('exec ${quoteShell(path)} relay')}',
  );

  String _windowsDaemonCommand(String path, String arguments) => _powerShell(
    r'''$ErrorActionPreference = 'Stop'
$info = New-Object System.Diagnostics.ProcessStartInfo
$info.UseShellExecute = $false
'''
    '\n\$info.FileName = ${_psLiteral(path)}'
    '\n\$info.Arguments = ${_psLiteral(arguments)}'
    r'''
$process = [System.Diagnostics.Process]::Start($info)
$process.WaitForExit()
exit $process.ExitCode
''',
  );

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
      if (port case final number?) ...['-p', '$number'],
      ...options,
      '--',
      host,
      command,
    ]);
  }

  Future<void> testAuthentication() async {
    await _run('echo sexy_terminal_ssh_ready');
  }

  Future<({String path, bool uploaded})> prepare(
    String executable,
    void Function(String) progress, {
    Future<bool> Function(String?)? confirmUpload,
  }) async {
    progress('Checking the remote daemon…');
    windows = RegExp(r'(?:^|\s)Windows_NT(?:\s|$)')
        .hasMatch(await _run(r'echo %OS% $env:OS'));
    if (windows) return _prepareWindows(executable, progress, confirmUpload);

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
        throw DaemonConnectionIssue(
          path.isEmpty ? DaemonIssue.missing : DaemonIssue.versionMismatch,
          path.isEmpty
              ? 'The daemon is not installed on $host.'
              : 'Installed daemon reports $installed. Expected sexy_terminald $daemonVersion.',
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

  Future<({String path, bool uploaded})> _prepareWindows(
    String executable,
    void Function(String) progress,
    Future<bool> Function(String?)? confirmUpload,
  ) async {
    const managed = r"$env:LOCALAPPDATA\sexy_terminald\bin\sexy_terminald.exe";
    final probe = await _run(
      _powerShell(
        '\$custom = ${_psLiteral(executable)}\n'
        '\$managed = "$managed"\n'
        '\$expected = ${_psLiteral('sexy_terminald $daemonVersion')}\n'
        r'''
$found = ''
$version = ''
$versioned = Join-Path (Join-Path (Split-Path -Parent $managed) ($expected -replace '^sexy_terminald ', '')) 'sexy_terminald.exe'
foreach ($candidate in @($custom, $versioned, $managed, 'sexy_terminald.exe')) {
    $resolved = Get-Command -Name $candidate -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$resolved) { continue }
    $reported = (& $resolved.Source --version | Out-String).Trim()
    if (!$found -or $reported -eq $expected) {
        $found = $resolved.Source
        $version = $reported
    }
    if ($version -eq $expected) { break }
}
[Console]::OutputEncoding = [Text.Encoding]::UTF8
[Console]::WriteLine("SEXY_DAEMON_PATH=$found")
[Console]::WriteLine("SEXY_DAEMON_VERSION=$version")
[Console]::WriteLine("SEXY_DAEMON_ARCH=$env:PROCESSOR_ARCHITECTURE")
''',
      ),
    );
    String? field(String key) => const LineSplitter()
        .convert(probe)
        .where((line) => line.startsWith('$key='))
        .lastOrNull
        ?.substring(key.length + 1);
    final path = field('SEXY_DAEMON_PATH');
    if (path == null)
      throw StateError('The Windows daemon check returned no result.');
    final version = field('SEXY_DAEMON_VERSION');
    if (path.isNotEmpty && version == 'sexy_terminald $daemonVersion') {
      return (path: path, uploaded: false);
    }
    final installed = path.isEmpty
        ? null
        : (version?.isNotEmpty == true ? version : 'unknown version');
    if (confirmUpload == null) {
      throw DaemonConnectionIssue(
        path.isEmpty ? DaemonIssue.missing : DaemonIssue.versionMismatch,
        path.isEmpty
            ? 'The daemon is not installed on $host.'
            : 'Installed daemon reports $installed. Expected sexy_terminald $daemonVersion.',
      );
    }
    if (field('SEXY_DAEMON_ARCH') != 'AMD64') {
      throw UnsupportedError(
        'Automatic Windows daemon upload requires an x86-64 Windows host.',
      );
    }
    final build = await findDaemonBuild('sexy_terminald-windows-x86_64.exe');
    if (build == null)
      throw StateError('The bundled Windows daemon is missing.');
    if (!await confirmUpload(installed))
      throw StateError('Daemon upload cancelled.');
    progress('Uploading the Windows daemon…');
    final expectedSize = await build.length();
    final random = Random.secure();
    final token = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final name = '.reminal-$token.part.exe';
    late String output;
    try {
      try {
        await _copyWindowsBuild(build, name);
      } on StateError catch (error) {
        appLog(AppLogTag.workspace, 'Windows SFTP upload: $error');
        progress('Uploading the Windows daemon over SSH…');
        try {
          await _run(
            _powerShell(
              '\$name = ${_psLiteral(name)}\n'
              '\$remaining = $expectedSize\n'
              r'''
$ErrorActionPreference = 'Stop'
$temp = Join-Path $HOME $name
$inputBytes = [Console]::OpenStandardInput()
$buffer = New-Object byte[] 65536
$file = [IO.File]::Create($temp)
try {
    while ($remaining -gt 0) {
        $count = [int][Math]::Min($remaining, $buffer.Length)
        $read = $inputBytes.Read($buffer, 0, $count)
        if ($read -eq 0) { throw 'SSH closed before the full daemon arrived.' }
        $file.Write($buffer, 0, $read)
        $remaining -= $read
    }
} finally {
    $file.Dispose()
}
''',
            ),
            upload: build,
          );
        } catch (fallbackError) {
          throw StateError(
            'Windows daemon upload failed.\nSFTP: $error\nSSH fallback: $fallbackError',
          );
        }
      }
      progress('Verifying the Windows daemon…');
      output = await _run(
        _powerShell(
          r"$ErrorActionPreference = 'Stop'"
          '\n'
          '\$target = "$managed"\n'
          '\$expected = ${_psLiteral('sexy_terminald $daemonVersion')}\n'
          '\$uploadName = ${_psLiteral(name)}\n'
          '\$expectedSize = $expectedSize\n'
          r'''
$dir = Split-Path -Parent $target
[IO.Directory]::CreateDirectory($dir) | Out-Null
$temp = Join-Path $HOME $uploadName
try {
    if ((Get-Item -LiteralPath $temp).Length -ne $expectedSize) { throw 'Incomplete daemon upload.' }
    if ((& $temp --version | Out-String).Trim() -ne $expected) { throw 'Unexpected daemon version.' }
    # Use an immutable version directory so a running executable can be replaced on upgrade.
    $versionDir = Join-Path $dir ($expected -replace '^sexy_terminald ', '')
    [IO.Directory]::CreateDirectory($versionDir) | Out-Null
    $target = Join-Path $versionDir 'sexy_terminald.exe'
    if (![IO.File]::Exists($target)) { [IO.File]::Move($temp, $target) }
    if ((& $target --version | Out-String).Trim() -ne $expected) { throw 'Unexpected installed daemon version.' }
    [Console]::OutputEncoding = [Text.Encoding]::UTF8
    [Console]::WriteLine("SEXY_DAEMON_PATH=$target")
} finally {
    if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
}
''',
        ),
      );
    } catch (_) {
      try {
        await _run(
          _powerShell(
            '\$name = ${_psLiteral(name)}\n'
            r'Remove-Item -LiteralPath (Join-Path $HOME $name) -ErrorAction SilentlyContinue',
          ),
        );
      } catch (error) {
        appLog(AppLogTag.workspace, 'Windows upload cleanup: $error');
      }
      rethrow;
    }
    final uploaded = const LineSplitter()
        .convert(output)
        .where((line) => line.startsWith('SEXY_DAEMON_PATH='))
        .lastOrNull;
    if (uploaded == null)
      throw StateError('Windows upload returned no executable path.');
    return (
      path: uploaded.substring('SEXY_DAEMON_PATH='.length),
      uploaded: true,
    );
  }

  Future<void> _copyWindowsBuild(File build, String destination) async {
    // Modern OpenSSH scp uses SFTP, so bytes travel independently of the shell.
    final target = host.contains(':') && !host.contains('[')
        ? host.replaceFirstMapped(
            RegExp(r'(^|@)([^@]+)$'),
            (match) => '${match[1]}[${match[2]}]',
          )
        : host;
    final process = await Process.start('scp', [
      '-B',
      '-o',
      'BatchMode=yes',
      '-o',
      'ConnectTimeout=5',
      '-o',
      compress ? 'Compression=yes' : 'Compression=no',
      if (port case final number?) ...['-P', '$number'],
      '--',
      build.absolute.path,
      '$target:$destination',
    ]);
    final output = process.stdout.drain<void>();
    final captured = StringBuffer();
    final diagnostics = _captureStderr(process, captured);
    try {
      final code = await process.exitCode.timeout(const Duration(seconds: 120));
      await output;
      final message = (await diagnostics).trim();
      if (code != 0) {
        throw StateError(
          message.isEmpty ? 'Windows SFTP upload failed ($code).' : message,
        );
      }
    } on TimeoutException {
      throw StateError(_timeoutMessage('Windows SFTP upload', 120, captured));
    } finally {
      process.kill();
    }
  }

  Future<bool?> daemonPortOccupied() async {
    if (windows) {
      final output = await _run(
        _powerShell(
          r"if (Get-NetTCPConnection -LocalPort 9876 -State Listen -ErrorAction SilentlyContinue) { 'occupied' } else { 'free' }",
        ),
      );
      return output.trim() == 'occupied';
    }
    final output = await _run(
      'command -v ss >/dev/null 2>&1 || exit 0; '
      'ss -H -ltn "sport = :9876" && printf "\\nSEXY_LISTENER_CHECKED\\n"',
    );
    if (!output.contains('SEXY_LISTENER_CHECKED')) return null;
    return output.split('SEXY_LISTENER_CHECKED').first.trim().isNotEmpty;
  }

  Future<void> startDaemon(String path) async {
    await _run(
      windows
          ? _windowsDaemonCommand(path, 'daemon start')
          : 'sh -c ${quoteShell('exec ${quoteShell(path)} daemon start')}',
    );
  }

  Future<void> restartDaemon(String path) async {
    await _run(
      windows
          ? _windowsDaemonCommand(path, 'daemon restart')
          : 'sh -c ${quoteShell('exec ${quoteShell(path)} daemon restart')}',
    );
  }

  Future<void> recoverUnresponsiveDaemon(String path) async {
    if (windows)
      throw UnsupportedError('Force recovery is available on Linux hosts.');

    const script = r'''
import os, re, select, signal, subprocess, sys

def listener():
    return subprocess.check_output(["ss", "-H", "-ltnp", "sport = :9876"], text=True)

entries = re.findall(r"pid=(\d+)", listener())
if len(set(entries)) != 1:
    sys.exit("Cannot identify a single owner of daemon port 9876.")
pid = int(entries[0])
if not hasattr(os, 'pidfd_open') or not hasattr(signal, 'pidfd_send_signal'):
    sys.exit("Force recovery requires Linux with pidfd support and Python 3.9 or newer.")
process = os.pidfd_open(pid)
try:
    executable = os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)")
    with open(f"/proc/{pid}/cmdline", "rb") as args_file:
        args = args_file.read().rstrip(b"\0").split(b"\0")
    if (os.path.basename(executable) != "sexy_terminald"
        or os.stat(f"/proc/{pid}").st_uid != os.getuid()
        or args[1:3] != [b"daemon", b"serve"]
        or f"pid={pid}," not in listener()):
        sys.exit("Port owner is not a verified daemon for this user.")
    cwd = os.readlink(f"/proc/{pid}/cwd")
    if len(args) != 3 and (len(args) != 5 or args[3] != b"--config"):
        sys.exit("Cannot preserve the daemon's launch arguments.")
    watcher = select.poll()
    watcher.register(process, select.POLLIN)
    signal.pidfd_send_signal(process, signal.SIGTERM)
    if not watcher.poll(2000):
        signal.pidfd_send_signal(process, signal.SIGKILL)
        if not watcher.poll(2000):
            sys.exit("The daemon process did not exit.")
finally:
    os.close(process)
os.chdir(cwd)
os.execv(sys.argv[1], [sys.argv[1], "daemon", "start", *map(os.fsdecode, args[3:])])
''';
    await _run('python3 -c ${quoteShell(script)} ${quoteShell(path)}');
  }

  Future<String> _run(String command, {File? upload}) async {
    final process = await spawn(command);
    final stdout = process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .join();
    final captured = StringBuffer();
    final stderr = _captureStderr(process, captured);
    Future<String> run() async {
      if (upload != null) await process.stdin.addStream(upload.openRead());
      await process.stdin.close();
      final code = await process.exitCode;
      final diagnostics = (await stderr).trim();
      if (code != 0) {
        final timedOut = diagnostics.toLowerCase().contains('timed out');
        if (code == 255) {
          throw DaemonConnectionIssue(
            timedOut ? DaemonIssue.sshTimeout : DaemonIssue.sshFailed,
            diagnostics.isEmpty ? 'SSH connection failed.' : diagnostics,
          );
        }
        throw StateError(
          diagnostics.isEmpty
              ? 'SSH setup exited with code $code.'
              : 'SSH command exited with code $code.\n$diagnostics',
        );
      }
      return stdout;
    }

    final seconds = upload == null ? 15 : 120;
    final operation = upload == null ? 'SSH command' : 'SSH upload';
    try {
      return await run().timeout(Duration(seconds: seconds));
    } on TimeoutException {
      throw StateError(_timeoutMessage(operation, seconds, captured));
    } on IOException catch (error) {
      final diagnostics = captured.toString().trimRight();
      if (diagnostics.isEmpty) rethrow;
      throw StateError('$error\n$diagnostics');
    } finally {
      process.kill();
    }
  }

  Future<String> _captureStderr(Process process, StringBuffer captured) async {
    await for (final text in process.stderr.transform(
      const Utf8Decoder(allowMalformed: true),
    )) {
      captured.write(text);
      appLog(AppLogTag.workspace, 'SSH setup: $text');
    }
    return captured.toString();
  }

  String _timeoutMessage(String operation, int seconds, StringBuffer captured) {
    final diagnostics = captured.toString().trimRight();
    return '$operation timed out after $seconds seconds.\n'
        '${diagnostics.isEmpty ? 'The process emitted no stderr before timing out.' : diagnostics}';
  }
}
