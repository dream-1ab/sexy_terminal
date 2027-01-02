#!/usr/bin/env python3
"""Build and stage sexy_terminald for Flutter or a single test platform."""

import argparse
import os
from pathlib import Path
import platform
import shutil
import subprocess
import tempfile

if __package__:
    from .daemon_version import DAEMON, ROOT, release_metadata, sync_versions
else:
    from daemon_version import DAEMON, ROOT, release_metadata, sync_versions

ASSETS = ROOT / "frontend/desktop/assets/daemon-binaries"
DEFAULT_OUTPUT = ROOT / "prebuild_binaries/sexy_terminald"
CROSS_TARGETS = {
    "linux-amd64": ("x86_64-unknown-linux-musl", "sexy_terminald-linux-x86_64"),
    "linux-arm64": ("aarch64-unknown-linux-musl", "sexy_terminald-linux-aarch64"),
    "windows-amd64": ("x86_64-pc-windows-gnu", "sexy_terminald-windows-x86_64.exe"),
}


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


def run_cargo(*args, env=None):
    command = ["cargo", *args]
    print("+", subprocess.list2cmdline(command), flush=True)
    subprocess.run(command, cwd=DAEMON, env=env, check=True)


def stage(source, directory, name):
    directory.mkdir(parents=True, exist_ok=True)
    destination = directory / name
    with tempfile.TemporaryDirectory(dir=directory) as staging:
        staged = Path(staging) / name
        shutil.copyfile(source, staged)
        staged.chmod(0o755)
        staged.replace(destination)
    print(f"Staged {destination}", flush=True)


def build(selected, output):
    release_metadata()
    native_mac = platform.system() == "Darwin"
    all_platforms = selected == "all"
    if selected == "macos" and not native_mac:
        raise ValueError("The native macOS daemon must be built on macOS.")

    cross_targets = (
        list(CROSS_TARGETS.values()) if all_platforms
        else [CROSS_TARGETS[selected]] if selected in CROSS_TARGETS
        else []
    )
    target_dir = DAEMON / os.environ.get("CARGO_TARGET_DIR", "target")
    artifacts = []
    if cross_targets:
        zig = find_zig()
        if zig is None:
            raise ValueError("Zig was not found. Install Zig or add it to PATH.")
        env = dict(os.environ)
        env["PATH"] = os.pathsep.join((str(zig.parent), env.get("PATH", "")))
        bundled_zig_lib = zig.parent / "lib"
        if (bundled_zig_lib / "std/std.zig").is_file():
            env.setdefault("ZIG_LIB_DIR", str(bundled_zig_lib))
        targets = [option for target, _ in cross_targets for option in ("--target", target)]
        run_cargo("zigbuild", "--release", "--locked", *targets, env=env)
        for target, name in cross_targets:
            executable = "sexy_terminald.exe" if name.endswith(".exe") else "sexy_terminald"
            artifacts.append((target_dir / target / "release" / executable, name))
    if native_mac and (all_platforms or selected == "macos"):
        run_cargo("build", "--release", "--locked")
        artifacts.append((
            target_dir / "release" / "sexy_terminald",
            f"sexy_terminald-macos-{platform.machine()}",
        ))

    for source, name in artifacts:
        stage(source, output, name)
        if output != ASSETS:
            stage(output / name, ASSETS, name)
    sync_versions(output, sync_mobile=all_platforms)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--platform", default="all", choices=("all", *CROSS_TARGETS, "macos"),
        help="build platform (default: all, including native macOS on a Mac)",
    )
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT, help="staged binary directory")
    args = parser.parse_args()
    try:
        build(args.platform, args.output.expanduser().resolve())
    except subprocess.CalledProcessError as error:
        parser.exit(error.returncode, f"Daemon build failed with exit status {error.returncode}.\n")
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
