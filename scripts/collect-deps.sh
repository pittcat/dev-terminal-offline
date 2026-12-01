#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
RUNTIME=${1:-"$ROOT/build/runtime"}
[[ -d "$RUNTIME/bin" ]] || { printf 'runtime not found: %s\n' "$RUNTIME" >&2; exit 1; }

RUNTIME="$RUNTIME" python3 - <<'PY'
import json
import os
from pathlib import Path
import re
import subprocess

runtime = Path(os.environ["RUNTIME"]).resolve()
system = {
    "linux-vdso.so.1", "ld-linux-x86-64.so.2", "libc.so.6", "libm.so.6",
    "libdl.so.2", "libpthread.so.0", "librt.so.1", "libutil.so.1",
    "libresolv.so.2", "libgcc_s.so.1", "libstdc++.so.6", "libcap.so.2",
    "libtinfo.so.6", "libncurses.so.6", "libncursesw.so.6",
}
forbidden = {"libc.so.6", "ld-linux-x86-64.so.2", "libgcc_s.so.1", "libstdc++.so.6"}
for path in runtime.joinpath("lib").rglob("*"):
    if path.name in forbidden:
        raise SystemExit(f"forbidden system ABI library bundled: {path}")

binaries = []
records = []
for root in (runtime / "bin", runtime / "lib"):
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.is_symlink():
            continue
        description = subprocess.check_output(["file", "-b", str(path)], text=True).strip()
        if "ELF" not in description:
            continue
        relative = str(path.relative_to(runtime))
        if "statically linked" in description or "static-pie linked" in description:
            binaries.append({"file": relative, "linkage": "static", "max_glibc": None})
            continue
        result = subprocess.run(["ldd", str(path)], text=True, capture_output=True)
        if result.returncode != 0:
            raise SystemExit(f"ldd failed for {relative}: {result.stderr.strip()}")
        if "statically linked" in result.stdout:
            binaries.append({"file": relative, "linkage": "static", "max_glibc": None})
            continue
        needed = []
        for line in result.stdout.splitlines():
            line = line.strip()
            if not line or line.startswith("linux-vdso"):
                continue
            if "not found" in line:
                raise SystemExit(f"unresolved dependency for {relative}: {line}")
            name = line.split()[0]
            if name.startswith("/"):
                name = Path(name).name
            if name.startswith("ld-linux"):
                category = "system"
            elif name in system:
                category = "system"
            elif "=>" in line:
                resolved = Path(line.split("=>", 1)[1].strip().split()[0]).resolve()
                category = "bundled" if runtime in resolved.parents else "unclassified"
            else:
                category = "unclassified"
            if category == "unclassified":
                raise SystemExit(f"unclassified dependency {name} required by {relative}")
            needed.append(name)
            records.append({"binary": relative, "library": name, "category": category})
        version_info = subprocess.check_output(["readelf", "--version-info", str(path)], text=True, stderr=subprocess.DEVNULL)
        versions = [tuple(map(int, match)) for match in re.findall(r"GLIBC_(\d+)\.(\d+)", version_info)]
        maximum = ".".join(map(str, max(versions))) if versions else None
        if maximum and tuple(map(int, maximum.split("."))) > (2, 35):
            raise SystemExit(f"{relative} requires GLIBC {maximum}, above Ubuntu 22.04 baseline 2.35")
        binaries.append({"file": relative, "linkage": "dynamic", "max_glibc": maximum})

report = {
    "schema_version": 1,
    "policy": {
        "system": "provided by supported Ubuntu targets",
        "bundled": "already present under runtime/lib",
        "optional": "none required by the prepared runtime",
        "forbidden": sorted(forbidden),
    },
    "binaries": binaries,
    "dependencies": records,
}
(runtime / "dependencies.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
print(f"dependency audit: {len(binaries)} ELF files, {len(records)} classified dynamic links")
PY
