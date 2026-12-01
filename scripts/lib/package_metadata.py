#!/usr/bin/env python3
import argparse
import hashlib
import json
import os
from datetime import datetime, timezone
from pathlib import Path

from manifest import load


def versions(path):
    result = {}
    for raw in path.read_text().splitlines():
        if not raw or raw.startswith("#"):
            continue
        key, value = raw.split("=", 1)
        result[key] = value.strip('"')
    return result


def build_time():
    epoch = os.environ.get("SOURCE_DATE_EPOCH")
    if epoch is not None:
        return datetime.fromtimestamp(int(epoch), timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def write_manifest(root, output):
    meta = versions(root / "versions.env")
    version = meta["DEV_TERMINAL_VERSION"]
    platform = meta["DEV_TERMINAL_PLATFORM"]
    supported = meta["DEV_TERMINAL_SUPPORTED_UBUNTU"].split()
    components = load(root / "manifest/components.yaml", "components")["components"]
    plugins = load(root / "manifest/plugins.yaml", "plugins")["plugins"]
    parsers = load(root / "manifest/parsers.yaml", "parsers")["parsers"]
    data = {
        "schema_version": 1,
        "project": "dev-terminal-offline",
        "version": version,
        "package_file": f"dev-terminal-offline-v{version}-{platform}.tar.gz",
        "build_time_utc": build_time(),
        "os": "linux",
        "architecture": "x86_64",
        "supported_platforms": [f"ubuntu-{item}-x86_64" for item in supported],
        "minimum_glibc": meta["DEV_TERMINAL_MIN_GLIBC"],
        "components": components,
        "plugins": plugins,
        "parsers": parsers,
        "dependencies": {
            "system": ["bash", "tar", "sha256sum", "glibc", "ld-linux", "terminfo", "libtinfo6", "libcap2"],
            "optional_system": ["git"],
            "bundled_lsp_servers": [],
            "configured_lsp_servers": ["clangd", "rust-analyzer", "basedpyright", "pyright", "lua-language-server", "bash-language-server", "cmake-language-server"],
        },
    }
    output.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")


def write_sums(root, output):
    lines = []
    for path in sorted(item for item in root.rglob("*") if item.is_file() and item != output):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"{digest}  {path.relative_to(root).as_posix()}")
    output.write_text("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("manifest", "sums"))
    parser.add_argument("root", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.action == "manifest":
        write_manifest(args.root.resolve(), args.output)
    else:
        write_sums(args.root.resolve(), args.output.resolve())


if __name__ == "__main__":
    main()
