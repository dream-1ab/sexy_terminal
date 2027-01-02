"""Read the release version from Cargo and synchronize Flutter metadata."""

import json
from pathlib import Path
import re
import sys
import tomllib

ROOT = Path(__file__).resolve().parents[3]
DAEMON = ROOT / "sexy_terminal_daemon/sexy_terminald"
MANIFEST = "manifest.json"


def release_metadata():
    version = tomllib.loads((DAEMON / "Cargo.toml").read_text())["package"]["version"]
    locked = next(
        package["version"]
        for package in tomllib.loads((DAEMON / "Cargo.lock").read_text())["package"]
        if package["name"] == "sexy_terminald"
    )
    if locked != version:
        raise ValueError("Daemon versions differ in Cargo.toml and Cargo.lock.")
    if not re.fullmatch(r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)", version):
        raise ValueError(f"Expected a stable major.minor.patch release version, got {version!r}.")
    major, minor, patch = map(int, version.split("."))
    build_number = major * 10_000 + minor * 100 + patch
    if minor > 99 or patch > 99 or not 0 < build_number <= 65_535:
        raise ValueError(f"Version {version} cannot be encoded as a shared app build number.")
    return {"version": version, "buildNumber": build_number}


def sync_versions(output, *, sync_mobile=True):
    metadata = release_metadata()
    app_version = f"{metadata['version']}+{metadata['buildNumber']}"
    projects = ["frontend/desktop"]
    if sync_mobile:
        projects.append("frontend/mobile")
    for project in projects:
        pubspec = ROOT / project / "pubspec.yaml"
        content = pubspec.read_text()
        updated, count = re.subn(r"(?m)^version:[^\n]*$", f"version: {app_version}", content)
        if count != 1:
            raise ValueError(f"Expected one version in {pubspec}.")
        if updated != content:
            pubspec.write_text(updated)

    if sync_mobile:
        # Mobile locks the desktop Flutter package as a local path dependency.
        # Updating that one entry lets the release build enforce every other lock.
        mobile_lock = ROOT / "frontend/mobile/pubspec.lock"
        content = mobile_lock.read_text()
        desktop = re.search(r"(?m)^  sexy_terminal:\n(?:^    [^\n]*\n)+", content)
        if not desktop or 'source: path' not in desktop[0] or 'path: "../desktop"' not in desktop[0]:
            raise ValueError(f"Expected the local desktop dependency in {mobile_lock}.")
        entry, count = re.subn(r'(?m)^    version: "[^"]+"$', f'    version: "{app_version}"', desktop[0])
        if count != 1:
            raise ValueError(f"Expected one desktop dependency version in {mobile_lock}.")
        if entry != desktop[0]:
            mobile_lock.write_text(content[:desktop.start()] + entry + content[desktop.end():])

    manifest = json.dumps(metadata, indent=2) + "\n"
    for directory in (Path(output), ROOT / "frontend/desktop/assets/daemon-binaries"):
        (directory / MANIFEST).write_text(manifest)


if __name__ == "__main__":
    sync_versions(sys.argv[1])
