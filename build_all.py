#!/usr/bin/env python3
"""Build and package sexy_terminal from an Apple Silicon Mac."""
import argparse
import base64
from datetime import datetime
import hashlib
import json
import os
from pathlib import Path, PureWindowsPath
import platform
import re
import shutil
import subprocess
import tempfile
import uuid
import zipfile

from frontend.desktop.tool.daemon_version import MANIFEST, release_metadata

ROOT = Path(__file__).resolve().parent
DAEMON = ROOT / "sexy_terminal_daemon/sexy_terminald"
DESKTOP = ROOT / "frontend/desktop"
MOBILE = ROOT / "frontend/mobile"
RELEASES = ROOT / "prebuild_binaries/releases"
ASSETS = DESKTOP / "assets/daemon-binaries"
BINARIES = (
    "sexy_terminald-macos-arm64",
    "sexy_terminald-linux-aarch64",
    "sexy_terminald-linux-x86_64",
    "sexy_terminald-windows-x86_64.exe",
)


def run(*args, cwd=ROOT, env=None, capture=False):
    print("+", subprocess.list2cmdline([str(arg) for arg in args[:5]]), flush=True)
    return subprocess.run(
        args, cwd=cwd, env=env, check=True, text=True,
        stdout=subprocess.PIPE if capture else None,
    ).stdout


def digest(data):
    return hashlib.sha256(data).hexdigest()


def powershell_literal(value):
    return "'" + str(value).replace("'", "''") + "'"


def find_zig():
    if executable := shutil.which("zig"):
        return Path(executable)
    for directory in (
        Path.home() / ".local/bin",
        Path("/opt/homebrew/bin"),
        Path("/usr/local/bin"),
        Path("/private/tmp/reminal-zig-0152/ziglang"),
    ):
        if executable := shutil.which("zig", path=str(directory)):
            return Path(executable)
    return None


def build_windows(args, staging, version):
    archive_name = f"sexy_terminal-release-{uuid.uuid4().hex}.zip"
    remote_archive = PureWindowsPath(args.windows_source) / archive_name
    literals = {key: powershell_literal(value) for key, value in {
        "share": args.windows_share,
        "destination": args.windows_source,
        "archive": remote_archive,
        "sdk": args.windows_flutter,
        "version": version,
    }.items()}
    script = f"""
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$share = {literals['share']}
$destination = {literals['destination']}
$sdk = {literals['sdk']}
if (!(Test-Path -LiteralPath $sdk)) {{ throw "Flutter SDK missing at $sdk" }}
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$share\\frontend\\desktop\\tool\\sync_windows_source.ps1" -Source $share -Destination $destination
if ($LASTEXITCODE) {{ exit $LASTEXITCODE }}
Set-Location -LiteralPath "$destination\\frontend\\desktop"
$env:PUB_HOSTED_URL = 'https://pub.dev'
& $sdk pub get --enforce-lockfile
if ($LASTEXITCODE) {{ exit $LASTEXITCODE }}
& $sdk build windows --release --no-pub
if ($LASTEXITCODE) {{ exit $LASTEXITCODE }}
$release = Join-Path $PWD 'build\\windows\\x64\\runner\\Release'
$exe = Join-Path $release 'sexy_terminal.exe'
$daemon = Join-Path $release 'data\\flutter_assets\\assets\\daemon-binaries\\sexy_terminald-windows-x86_64.exe'
foreach ($file in @($exe, $daemon)) {{
    $bytes = [IO.File]::ReadAllBytes($file)
    if ([BitConverter]::ToUInt16($bytes, [BitConverter]::ToInt32($bytes,60)+4) -ne 0x8664) {{
        throw "Expected Windows x64 executable: $file"
    }}
}}
if ((& $daemon --version) -ne ('sexy_terminald ' + {literals['version']})) {{ throw 'Wrong Windows daemon version' }}
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($release, {literals['archive']})
"""
    ssh = ("ssh", "-T", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10", args.windows_host)

    def remote(command):
        encoded = base64.b64encode(command.encode("utf-16le")).decode("ascii")
        return (*ssh, "powershell.exe", "-NoProfile", "-NonInteractive",
                "-EncodedCommand", encoded)

    try:
        run(*remote(script))
        # The Parallels source share can be read-only from the guest.
        download = f"""
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$stream = [IO.File]::OpenRead({literals['archive']})
try {{ $stream.CopyTo([Console]::OpenStandardOutput()) }} finally {{ $stream.Dispose() }}
"""
        print("Collecting Windows release over SSH", flush=True)
        with (staging / "sexy_terminal-windows-x64.zip").open("wb") as output:
            subprocess.run(remote(download), stdout=output, check=True)
    finally:
        subprocess.run(remote(
            f"if (Test-Path -LiteralPath {literals['archive']}) "
            f"{{ Remove-Item -LiteralPath {literals['archive']} }}"
        ), check=False)


def verify_archive(path, expected, required=(), android=False):
    with zipfile.ZipFile(path) as archive:
        entries = {name.replace("\\", "/"): name for name in archive.namelist()}
        for name in required:
            if name not in entries:
                raise RuntimeError(f"{path.name} is missing {name}")
        for binary, checksum in expected.items():
            matches = [name for key, name in entries.items() if key.endswith(f"/daemon-binaries/{binary}")]
            if len(matches) != 1 or digest(archive.read(matches[0])) != checksum:
                raise RuntimeError(f"{path.name} does not contain the staged {binary}")
        if android:
            libraries = {name for name in entries if name.startswith("lib/") and name.endswith(".so")}
            abis = {name.split("/")[1] for name in libraries}
            wanted = {"arm64-v8a", "x86_64"}
            if abis != wanted or any(
                f"lib/{abi}/libsexy_terminal_ssh.so" not in libraries for abi in wanted
            ):
                raise RuntimeError(f"{path.name} has unexpected Android libraries: {sorted(abis)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--flutter", type=Path, default=ROOT / ".fvm/flutter_sdk/bin/flutter")
    parser.add_argument("--windows-host", default="10.211.55.5")
    parser.add_argument("--windows-share", default=r"\\Mac\ReMinal")
    parser.add_argument("--windows-source", default=r"C:\Users\macbookpro\Desktop\temp\sexy_terminal")
    parser.add_argument("--windows-flutter", default=r"C:\Users\macbookpro\fvm\versions\main\bin\flutter.bat")
    parser.add_argument("--orb-machine", default="Ubuntu-ARM64")
    parser.add_argument("--android-ndk", type=Path, default=os.getenv("ANDROID_NDK_HOME"))
    args = parser.parse_args()
    if platform.system() != "Darwin" or platform.machine() != "arm64":
        parser.error("Run this release build on an Apple Silicon Mac.")
    flutter = args.flutter.expanduser().resolve()
    sdk = Path(os.environ.get("ANDROID_HOME") or Path.home() / "Library/Android/sdk")
    ndks = sorted(
        (path for path in (sdk / "ndk").glob("*") if re.fullmatch(r"\d+(\.\d+)+", path.name)),
        key=lambda path: tuple(map(int, path.name.split("."))),
    )
    ndk = args.android_ndk or (ndks[-1] if ndks else None)
    if not flutter.is_file() or not ndk or not (ndk / "toolchains/llvm/prebuilt").is_dir():
        parser.error("Set --flutter and --android-ndk to the installed SDK and NDK.")
    zig = find_zig()
    if zig is None:
        parser.error("Zig was not found. Install it once with 'brew install zig'.")
    for command in ("cargo", "cargo-zigbuild", "orb", "ssh", "xcodebuild"):
        if not shutil.which(command):
            parser.error(f"{command} is required on PATH.")
    # Both committed Flutter lockfiles use pub.dev. Match them even if the
    # host's interactive shell uses a different package mirror.
    env = dict(os.environ, ANDROID_NDK_HOME=str(ndk.resolve()),
               ANDROID_HOME=str(sdk.resolve()), PUB_HOSTED_URL="https://pub.dev")
    env["PATH"] = os.pathsep.join((str(zig.parent), os.environ.get("PATH", "")))
    bundled_zig_lib = zig.parent / "lib"
    if (bundled_zig_lib / "std/std.zig").is_file():
        env.setdefault("ZIG_LIB_DIR", str(bundled_zig_lib))
    metadata = release_metadata()
    version = metadata["version"]
    destination = RELEASES / version
    if destination.exists():
        destination /= datetime.now().strftime("build-%Y%m%d-%H%M%S-%f")
    RELEASES.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=f".{version}-", dir=RELEASES) as temp:
        staging = Path(temp)
        run("cargo", "test", "--locked", cwd=DAEMON)
        run("bash", "frontend/desktop/tool/build_daemon.sh", env=env)
        daemons = staging / "daemon"
        daemons.mkdir()
        source_manifest = ROOT / "prebuild_binaries/sexy_terminald" / MANIFEST
        manifest = source_manifest.read_bytes()
        if json.loads(manifest) != metadata or (ASSETS / MANIFEST).read_bytes() != manifest:
            raise RuntimeError("Staged daemon manifests differ from the release metadata.")
        shutil.copy2(source_manifest, daemons / MANIFEST)
        expected = {MANIFEST: digest(manifest)}
        for name in BINARIES:
            source = ROOT / "prebuild_binaries/sexy_terminald" / name
            checksum = digest(source.read_bytes())
            if digest((ASSETS / name).read_bytes()) != checksum:
                raise RuntimeError(f"Flutter daemon asset differs from staged file: {name}")
            if "windows" not in name:
                invocation = ["orb", "-m", args.orb_machine] if "linux" in name else []
                reported = run(*invocation, source, "--version", capture=True).strip()
                if reported != f"sexy_terminald {version}":
                    raise RuntimeError(f"{name} reported {reported!r}")
            shutil.copy2(source, daemons / name)
            expected[name] = checksum
        for project in (DESKTOP, MOBILE):
            run(flutter, "pub", "get", "--enforce-lockfile", cwd=project, env=env)
            run(flutter, "test", "--no-pub", cwd=project, env=env)
        run(flutter, "build", "macos", "--release", "--no-pub", cwd=DESKTOP, env=env)
        mac_archive = staging / "sexy_terminal-macos-arm64.zip"
        run("ditto", "-c", "-k", "--keepParent",
            DESKTOP / "build/macos/Build/Products/Release/sexy_terminal.app", mac_archive)
        build_windows(args, staging, version)
        for target in ("aarch64-linux-android", "x86_64-linux-android"):
            run("bash", MOBILE / "tool/stage_ssh_library.sh", target, env=env)
        run(flutter, "build", "apk", "--release", "--no-pub",
            "--target-platform", "android-arm64,android-x64", cwd=MOBILE, env=env)
        android = staging / "sexy_terminal-android-arm64-x64.apk"
        shutil.copy2(MOBILE / "build/app/outputs/flutter-apk/app-release.apk", android)
        verify_archive(mac_archive, expected, ("sexy_terminal.app/Contents/MacOS/sexy_terminal",))
        verify_archive(staging / "sexy_terminal-windows-x64.zip", expected,
                       ("sexy_terminal.exe", "flutter_windows.dll", "data/app.so", "data/icudtl.dat"))
        verify_archive(android, expected, android=True)
        (staging / "SHA256SUMS").write_text("".join(
            f"{digest(path.read_bytes())}  {path.relative_to(staging).as_posix()}\n"
            for path in sorted(staging.rglob("*")) if path.is_file()
        ))
        staging.rename(destination)
    print(f"Release ready at {destination}")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        raise SystemExit(
            f"{Path(error.cmd[0]).name} exited with status {error.returncode}. See the output above."
        ) from None
    except (OSError, RuntimeError, zipfile.BadZipFile) as error:
        raise SystemExit(str(error)) from None
