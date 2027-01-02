#!/usr/bin/env python3
"""Download the official ACP registry and render its SVG logos for desktop.

Requires curl and: python3 -m pip install resvg-py==0.6.0 Pillow
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
import json
from pathlib import Path
import re
import subprocess
import sys
from urllib.parse import urlsplit

REGISTRY_URL = "https://cdn.agentclientprotocol.com/registry/v1/latest/registry.json"
DEFAULT_OUTPUT = Path(__file__).resolve().parent.parent / "assets" / "agent_registry"
DAEMON_CATALOG = Path(__file__).resolve().parents[3] / "sexy_terminal_daemon/sexy_terminal_acp/src/registry.json"
MAX_DOWNLOAD_BYTES = 8 * 1024 * 1024


def download(url):
    if urlsplit(url).scheme != "https":
        raise ValueError(f"Expected an HTTPS URL: {url}")
    return subprocess.run(
        [
            "curl", "--fail", "--silent", "--show-error", "--location",
            "--proto", "=https", "--proto-redir", "=https", "--max-time", "20",
            "--max-filesize", str(MAX_DOWNLOAD_BYTES), url,
        ],
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    ).stdout


def render_logo(svg):
    from PIL import Image
    from resvg_py import svg_to_bytes

    size = 128
    rendered = svg_to_bytes(svg_string=svg.decode("utf-8-sig"), width=size, height=size)
    with Image.open(BytesIO(rendered)) as source:
        logo = source.convert("RGBA")
    canvas = Image.new("RGBA", (size, size))
    canvas.paste(logo, ((size - logo.width) // 2, (size - logo.height) // 2))
    encoded = BytesIO()
    canvas.save(encoded, format="PNG")
    return encoded.getvalue()


def download_registry(output):
    registry = download(REGISTRY_URL)
    agents = json.loads(registry)["agents"]
    icons = {}
    for agent in agents:
        url = agent.get("icon")
        if not url:
            continue
        agent_id = agent["id"]
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]*", agent_id) or agent_id in icons:
            raise ValueError(f"Invalid or duplicate agent ID: {agent_id!r}")
        icons[agent_id] = url

    def fetch_logo(entry):
        agent_id, url = entry
        try:
            svg = download(url)
            png = render_logo(svg)
        except Exception as error:
            raise RuntimeError(f"Could not render {agent_id} from {url}: {error}") from error
        return agent_id, svg, png

    with ThreadPoolExecutor(max_workers=8) as pool:
        logos = list(pool.map(fetch_logo, icons.items()))

    svg_dir = output / "svg"
    png_dir = output / "png"
    svg_dir.mkdir(parents=True, exist_ok=True)
    png_dir.mkdir(parents=True, exist_ok=True)
    for agent_id, svg, png in logos:
        (svg_dir / f"{agent_id}.svg").write_bytes(svg)
        (png_dir / f"{agent_id}.png").write_bytes(png)
    (output / "registry.json").write_bytes(registry)
    if output.resolve() == DEFAULT_OUTPUT:
        DAEMON_CATALOG.write_bytes(registry)
    print(f"Downloaded {len(agents)} registry entries and rendered {len(logos)} logos in {output}")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    args = parser.parse_args()
    try:
        import PIL
        import resvg_py
    except ImportError:
        parser.exit(1, "Install dependencies: python3 -m pip install resvg-py==0.6.0 Pillow\n")
    try:
        download_registry(args.output)
    except (OSError, ValueError, KeyError, RuntimeError, subprocess.SubprocessError) as error:
        if isinstance(error, subprocess.CalledProcessError):
            print(error.stderr.decode(errors="replace").strip(), file=sys.stderr)
        else:
            print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
