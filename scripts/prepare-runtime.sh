#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
DOWNLOAD_DIR=${DEV_TERMINAL_DOWNLOAD_DIR:-"$ROOT/.cache/downloads"}
BUILD_DIR="$ROOT/build"
EXTRACT_DIR="$BUILD_DIR/extracted"
WORK="$BUILD_DIR/runtime.work"
RUNTIME="$BUILD_DIR/runtime"

for tool in python3 tar dpkg-deb file readelf; do
  command -v "$tool" >/dev/null 2>&1 || { printf 'missing build tool: %s\n' "$tool" >&2; exit 1; }
done

rm -rf -- "$WORK" "$EXTRACT_DIR"
mkdir -p "$WORK/bin" "$WORK/lib" "$WORK/share" "$EXTRACT_DIR"
trap 'rm -rf -- "$WORK"' EXIT

records=$(python3 "$ROOT/scripts/lib/manifest.py" components tsv name version asset url sha256 kind prefix binary)
while IFS=$'\t' read -r name version asset url expected kind prefix binary; do
  archive="$DOWNLOAD_DIR/$asset"
  [[ -f "$archive" ]] || { printf 'missing verified download: %s; run scripts/download.sh first\n' "$archive" >&2; exit 1; }
  printf '%s  %s\n' "$expected" "$archive" | sha256sum --check --status || { printf 'checksum mismatch: %s\n' "$archive" >&2; exit 1; }
  destination="$EXTRACT_DIR/$name"
  mkdir -p "$destination"
  case "$kind" in
    deb) dpkg-deb -x "$archive" "$destination" ;;
    tar.gz) tar -xzf "$archive" -C "$destination" --no-same-owner --no-same-permissions ;;
    binary) cp -a "$archive" "$destination/$binary"; chmod 0755 "$destination/$binary" ;;
    *) printf 'unsupported archive kind: %s\n' "$kind" >&2; exit 1 ;;
  esac
  printf 'prepared %-12s %s\n' "$name" "$version"
done <<< "$records"

cp -a "$EXTRACT_DIR/nvim/nvim-linux-x86_64/bin/nvim" "$WORK/bin/nvim"
cp -a "$EXTRACT_DIR/nvim/nvim-linux-x86_64/lib/nvim" "$WORK/lib/nvim"
cp -a "$EXTRACT_DIR/nvim/nvim-linux-x86_64/share/nvim" "$WORK/share/nvim"
cp -a "$EXTRACT_DIR/zsh/bin/zsh" "$WORK/bin/zsh"
cp -a "$EXTRACT_DIR/gitstatusd/gitstatusd-linux-x86_64" "$WORK/bin/gitstatusd"

zsh_modules="$EXTRACT_DIR/zsh/usr/lib/x86_64-linux-gnu/zsh/5.8.1/zsh"
modules=(complete.so complist.so computil.so compctl.so zle.so zutil.so parameter.so zleparameter.so datetime.so stat.so files.so system.so langinfo.so terminfo.so termcap.so cap.so nearcolor.so mapfile.so mathfunc.so regex.so zselect.so sched.so zpty.so zprof.so attr.so clone.so rlimits.so newuser.so net/socket.so param/private.so)
for module in "${modules[@]}"; do
  mkdir -p "$WORK/lib/zsh/5.8.1/zsh/$(dirname -- "$module")"
  cp -a "$zsh_modules/$module" "$WORK/lib/zsh/5.8.1/zsh/$module"
done
mkdir -p "$WORK/share/zsh"
cp -a "$EXTRACT_DIR/zsh-common/usr/share/zsh/functions" "$WORK/share/zsh/functions"
cp -a "$EXTRACT_DIR/zsh-common/usr/share/zsh/help" "$WORK/share/zsh/help"
cp -a "$EXTRACT_DIR/zsh-common/usr/share/zsh/5.8.1/scripts" "$WORK/share/zsh/scripts"

cp -a "$EXTRACT_DIR/fzf/fzf" "$WORK/bin/fzf"
cp -a "$EXTRACT_DIR/ripgrep/ripgrep-14.1.1-x86_64-unknown-linux-musl/rg" "$WORK/bin/rg"
cp -a "$EXTRACT_DIR/fd/fd-v10.2.0-x86_64-unknown-linux-musl/fd" "$WORK/bin/fd"
cp -a "$EXTRACT_DIR/bat/bat-v0.25.0-x86_64-unknown-linux-musl/bat" "$WORK/bin/bat"
cp -a "$EXTRACT_DIR/zoxide/zoxide" "$WORK/bin/zoxide"
chmod 0755 "$WORK/bin/"*

python3 - "$ROOT" "$WORK" <<'PY'
import json
from pathlib import Path
import sys
root, runtime = map(Path, sys.argv[1:])
sys.path.insert(0, str(root / "scripts" / "lib"))
from manifest import load
components = load(root / "manifest" / "components.yaml", "components")["components"]
report = {
    "schema_version": 1,
    "platform": "linux-x86_64",
    "components": [
        {key: component[key] for key in ("name", "version", "asset", "sha256", "license")}
        for component in components
    ],
}
(runtime / "manifest.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
PY

rm -rf -- "$RUNTIME"
mv -- "$WORK" "$RUNTIME"
trap - EXIT
"$ROOT/scripts/collect-deps.sh" "$RUNTIME"
printf 'runtime ready: %s\n' "$RUNTIME"
