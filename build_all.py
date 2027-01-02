#!/usr/bin/env python3
"""Build and package sexy_terminal from an Apple Silicon Mac."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path, PureWindowsPath
import platform
import re
import shlex
import shutil
import subprocess
import sys
import tarfile
import tempfile
import uuid
import zipfile

from frontend.desktop.tool.build_daemon import find_zig
from frontend.desktop.tool.daemon_version import MANIFEST, release_metadata

ROOT = Path(__file__).resolve().parent
DAEMON = ROOT / "sexy_terminal_daemon/sexy_terminald"
DESKTOP = ROOT / "frontend/desktop"
MOBILE = ROOT / "frontend/mobile"
RELEASES = ROOT / "prebuild_binaries/releases"
ASSETS = DESKTOP / "assets/daemon-binaries"
BINARIES = {
    "macos": ("sexy_terminald-macos-arm64",),
    "linux": ("sexy_terminald-linux-aarch64", "sexy_terminald-linux-x86_64"),
    "windows": ("sexy_terminald-windows-x86_64.exe",),
}
ALL_BINARIES = BINARIES["macos"] + BINARIES["linux"] + BINARIES["windows"]
PLATFORMS = ("all", "macos", "windows", "android", "linux", "linux-amd64")
DAEMON_PLATFORMS = {
    "all": "all",
    "macos": "macos",
    "linux": "linux-arm64",
    "linux-amd64": "linux-amd64",
    "windows": "windows-amd64",
    # Mobile can upload Linux/Windows daemons to hosts; keep all bundled assets.
    "android": "all",
}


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


def orb_ssh(machine, *command):
    return (
        "ssh", "-T", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10",
        f"{machine}@orb", shlex.join(str(arg) for arg in command),
    )


def build_linux(machine, flutter, arch, staging, expected):
    guest_arch, bundle_arch, elf_machine = {
        "arm64": ("aarch64", "arm64", "AArch64"),
        "amd64": ("x86_64", "x64", "Advanced Micro Devices X86-64"),
    }[arch]
    archive = staging / f"sexy_terminal-linux-{arch}.tar.gz"
    script = r"""
set -euo pipefail
if [[ $(uname -m) != "$4" ]]; then
    echo "The Linux build requires a $4 guest." >&2
    exit 1
fi
flutter=$1
if [[ -z $flutter ]]; then
    if [[ -x $HOME/fvm/versions/main/bin/flutter ]]; then
        flutter=$HOME/fvm/versions/main/bin/flutter
    else
        flutter=$(command -v flutter || true)
    fi
    if [[ -z $flutter ]]; then
        flutter=$(find "$HOME/fvm/versions" -path '*/bin/flutter' -type f 2>/dev/null | sort -V | tail -n 1) || true
    fi
fi
if [[ -z $flutter || ! -x $flutter ]]; then
    echo "Set the Linux Flutter executable path for this Orb guest." >&2
    exit 1
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tar -C "$2" --exclude=build --exclude=.dart_tool --exclude=ephemeral \
    --exclude=.flutter-plugins-dependencies --exclude=.git -cf - . | tar -C "$work" -xf -
cd "$work"
export PUB_HOSTED_URL=https://pub.dev
# The guest SDK can pin different versions of Flutter SDK dependencies.
# Resolve them in this temporary copy, leaving the repository lockfile intact.
"$flutter" pub get
"$flutter" test --no-pub
"$flutter" build linux --release --no-pub
bundle=build/linux/$5/release/bundle
LC_ALL=C readelf -h "$bundle/sexy_terminal" | grep -F "$6"
tar -C "$bundle" -czf "$3" .
"""
    run(*orb_ssh(
        machine, "bash", "-c", script, "build-linux", flutter or "", DESKTOP, archive,
        guest_arch, bundle_arch, elf_machine,
    ))
    with tarfile.open(archive, "r:gz") as bundle:
        for name in ("./sexy_terminal", "./lib/libflutter_linux_gtk.so",
                     "./lib/libapp.so", "./data/icudtl.dat"):
            member = bundle.getmember(name)
            if not member.isfile() or (name == "./sexy_terminal" and not member.mode & 0o111):
                raise RuntimeError(f"{archive.name} has an invalid bundle entry {name}")
        for name, checksum in expected.items():
            asset = bundle.extractfile(f"./data/flutter_assets/assets/daemon-binaries/{name}")
            if asset is None or digest(asset.read()) != checksum:
                raise RuntimeError(f"{archive.name} does not contain the staged {name}")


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
    parser.add_argument("--platform", choices=PLATFORMS, default="all",
                        help="build target (default: all). Use a single platform for faster dev/test builds.")
    parser.add_argument("--flutter", type=Path, default=ROOT / ".fvm/flutter_sdk/bin/flutter")
    parser.add_argument("--windows-host", default="10.211.55.5")
    parser.add_argument("--windows-share", default=r"\\Mac\ReMinal")
    parser.add_argument("--windows-source", default=r"C:\Users\macbookpro\Desktop\temp\sexy_terminal")
    parser.add_argument("--windows-flutter", default=r"C:\Users\macbookpro\fvm\versions\main\bin\flutter.bat")
    parser.add_argument("--orb-machine", default="Ubuntu-ARM64")
    parser.add_argument("--android-ndk", type=Path, default=os.getenv("ANDROID_NDK_HOME"))
    parser.add_argument("--orb-amd64-machine", default="Ubuntu-x64")
    parser.add_argument("--linux-flutter", help="Flutter executable path inside the ARM64 guest")
    parser.add_argument("--linux-amd64-flutter", help="Flutter executable path inside the AMD64 guest")
    args = parser.parse_args()
    selected = args.platform
    if platform.system() != "Darwin" or platform.machine() != "arm64":
        parser.error("Run this release build on an Apple Silicon Mac.")
    flutter = args.flutter.expanduser().resolve()
    if selected not in ("linux", "linux-amd64") and not flutter.is_file():
        parser.error("Set --flutter to the installed Flutter SDK.")

    build_linux_arm64 = selected in ("all", "linux")
    build_linux_amd64 = selected in ("all", "linux-amd64")
    build_macos = selected in ("all", "macos")
    build_windows_target = selected in ("all", "windows")
    build_android_target = selected in ("all", "android")

    sdk = Path(os.environ.get("ANDROID_HOME") or Path.home() / "Library/Android/sdk")
    ndks = sorted(
        (path for path in (sdk / "ndk").glob("*") if re.fullmatch(r"\d+(\.\d+)+", path.name)),
        key=lambda path: tuple(map(int, path.name.split("."))),
    )
    ndk = args.android_ndk or (ndks[-1] if ndks else None)
    if build_android_target and (not ndk or not (ndk / "toolchains/llvm/prebuilt").is_dir()):
        parser.error("Set --android-ndk to the installed NDK for Android builds.")

    required = ["cargo"]
    if selected != "macos":
        # macOS-only daemon build uses native cargo build; other selections need
        # cross-build tooling for staged daemon binaries.
        required += ["cargo-zigbuild"]
    if build_macos:
        required += ["xcodebuild"]
    # Linux daemon binaries are version-checked through Orb when they are staged.
    if build_linux_arm64 or build_linux_amd64 or build_android_target or build_windows_target:
        required += ["ssh"]
    for command in required:
        if not shutil.which(command):
            parser.error(f"{command} is required on PATH for --platform {selected}.")

    zig = None
    if selected != "macos":
        zig = find_zig()
        if zig is None:
            parser.error("Zig was not found. Install it once with 'brew install zig'.")

    # Both committed Flutter lockfiles use pub.dev. Match them even if the
    # host's interactive shell uses a different package mirror.
    env = dict(os.environ, PUB_HOSTED_URL="https://pub.dev")
    if ndk:
        env["ANDROID_NDK_HOME"] = str(ndk.resolve())
        env["ANDROID_HOME"] = str(sdk.resolve())
    if zig is not None:
        env["PATH"] = os.pathsep.join((str(zig.parent), os.environ.get("PATH", "")))
        bundled_zig_lib = zig.parent / "lib"
        if (bundled_zig_lib / "std/std.zig").is_file():
            env.setdefault("ZIG_LIB_DIR", str(bundled_zig_lib))

    metadata = release_metadata()
    version = metadata["version"]
    destination = RELEASES / version
    destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=f".{version}-", dir=RELEASES) as temp:
        staging = Path(temp)
        run("cargo", "test", "--locked", cwd=DAEMON)
        run(sys.executable, "frontend/desktop/tool/build_daemon.py",
            "--platform", DAEMON_PLATFORMS[selected], env=env)
        daemons = staging / "daemon"
        daemons.mkdir()
        source_manifest = ROOT / "prebuild_binaries/sexy_terminald" / MANIFEST
        manifest = source_manifest.read_bytes()
        if json.loads(manifest) != metadata or (ASSETS / MANIFEST).read_bytes() != manifest:
            raise RuntimeError("Staged daemon manifests differ from the release metadata.")
        shutil.copy2(source_manifest, daemons / MANIFEST)
        expected = {MANIFEST: digest(manifest)}

        verify_names = ALL_BINARIES if selected == "all" else {
            "macos": BINARIES["macos"],
            "linux": (BINARIES["linux"][0],),
            "linux-amd64": (BINARIES["linux"][1],),
            "windows": BINARIES["windows"],
            # Android bundles desktop daemon assets for host uploads.
            "android": ALL_BINARIES,
        }[selected]
        for name in verify_names:
            source = ROOT / "prebuild_binaries/sexy_terminald" / name
            checksum = digest(source.read_bytes())
            if digest((ASSETS / name).read_bytes()) != checksum:
                raise RuntimeError(f"Flutter daemon asset differs from staged file: {name}")
            if "windows" not in name:
                invocation = (source, "--version")
                if "linux" in name:
                    machine = args.orb_amd64_machine if name.endswith("-x86_64") else args.orb_machine
                    invocation = orb_ssh(machine, *invocation)
                reported = run(*invocation, capture=True).strip()
                if reported != f"sexy_terminald {version}":
                    raise RuntimeError(f"{name} reported {reported!r}")
            shutil.copy2(source, daemons / name)
            expected[name] = checksum

        projects = []
        if build_macos or build_windows_target:
            projects.append(DESKTOP)
        if build_android_target:
            projects.append(MOBILE)
        for project in projects:
            run(flutter, "pub", "get", "--enforce-lockfile", cwd=project, env=env)
            run(flutter, "test", "--no-pub", cwd=project, env=env)

        if build_macos:
            run(flutter, "build", "macos", "--release", "--no-pub", cwd=DESKTOP, env=env)
            mac_archive = staging / "sexy_terminal-macos-arm64.zip"
            run("ditto", "-c", "-k", "--keepParent",
                DESKTOP / "build/macos/Build/Products/Release/sexy_terminal.app", mac_archive)
            verify_archive(mac_archive, expected, ("sexy_terminal.app/Contents/MacOS/sexy_terminal",))

        if build_linux_arm64:
            build_linux(args.orb_machine, args.linux_flutter, "arm64", staging, expected)
        if build_linux_amd64:
            build_linux(args.orb_amd64_machine, args.linux_amd64_flutter, "amd64", staging, expected)

        if build_windows_target:
            build_windows(args, staging, version)
            verify_archive(staging / "sexy_terminal-windows-x64.zip", expected,
                           ("sexy_terminal.exe", "flutter_windows.dll", "data/app.so", "data/icudtl.dat"))

        if build_android_target:
            for target in ("aarch64-linux-android", "x86_64-linux-android"):
                run("bash", MOBILE / "tool/stage_ssh_library.sh", target, env=env)
            run(flutter, "build", "apk", "--release", "--no-pub",
                "--target-platform", "android-arm64,android-x64", cwd=MOBILE, env=env)
            android = staging / "sexy_terminal-android-arm64-x64.apk"
            shutil.copy2(MOBILE / "build/app/outputs/flutter-apk/app-release.apk", android)
            verify_archive(android, expected, android=True)

        checksums = destination / "SHA256SUMS"
        existing = checksums.read_text().splitlines() if checksums.exists() else []
        staged = {path.relative_to(staging).as_posix() for path in staging.rglob("*") if path.is_file()}
        merged = [line for line in existing if line.split("  ", 1)[-1] not in staged]
        merged.extend(
            f"{digest(path.read_bytes())}  {path.relative_to(staging).as_posix()}"
            for path in sorted(staging.rglob("*")) if path.is_file()
        )
        (staging / "SHA256SUMS").write_text("".join(line + "\n" for line in merged))
        for path in sorted(staging.rglob("*")):
            target = destination / path.relative_to(staging)
            if path.is_dir():
                target.mkdir(parents=True, exist_ok=True)
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            Path(path).replace(target)
    label = "Release" if selected == "all" else f"{selected} build"
    print(f"{label} ready at {destination}")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        raise SystemExit(
            f"{Path(error.cmd[0]).name} exited with status {error.returncode}. See the output above."
        ) from None
    except (OSError, RuntimeError, KeyError, tarfile.TarError, zipfile.BadZipFile) as error:
        raise SystemExit(str(error)) from None
