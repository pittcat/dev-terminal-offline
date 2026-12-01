#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
SOURCE_CACHE=${DEV_TERMINAL_PLUGIN_SOURCE_DIR:-"$ROOT/.cache/plugins"}
WORK="$ROOT/build/config.work"
CACHE_WORK="$ROOT/build/cache.work"

rm -rf -- "$WORK" "$CACHE_WORK"
mkdir -p "$WORK" "$CACHE_WORK/zsh/plugins" "$CACHE_WORK/nvim/lazy"
trap 'rm -rf -- "$WORK" "$CACHE_WORK"' EXIT

cp -a "$ROOT/configs/zsh" "$WORK/zsh"
cp -a "$ROOT/configs/nvim" "$WORK/nvim"
mkdir -p "$WORK/fzf"
cp -a "$ROOT/configs/fzf/fzf.zsh" "$WORK/fzf/fzf.zsh"
cp -a "$SOURCE_CACHE/fzf/shell/key-bindings.zsh" "$WORK/fzf/key-bindings.zsh"
cp -a "$SOURCE_CACHE/fzf/shell/completion.zsh" "$WORK/fzf/completion.zsh"

records=$(python3 "$ROOT/scripts/lib/manifest.py" plugins tsv name kind commit)
while IFS=$'\t' read -r name kind commit; do
  case "$kind" in zsh|nvim|nvim-config) ;; *) continue ;; esac
  source="$SOURCE_CACHE/$name"
  [[ -d "$source/.git" ]] || { printf 'missing pinned plugin source: %s; run scripts/download-plugins.sh\n' "$name" >&2; exit 1; }
  [[ $(git -C "$source" rev-parse HEAD) == "$commit" ]] || { printf 'plugin pin mismatch: %s\n' "$name" >&2; exit 1; }
  if [[ "$kind" == zsh ]]; then
    destination="$CACHE_WORK/zsh/plugins/$name"
  else
    destination="$CACHE_WORK/nvim/lazy/$name"
  fi
  if [[ "$kind" == nvim-config ]]; then
    git -C "$source" show "$commit:LICENSE.md" > "$WORK/nvim/kickstart-LICENSE.md"
    continue
  fi
  mkdir -p "$destination"
  git -C "$source" archive "$commit" | tar -x -C "$destination"
  if [[ $kind == nvim && $name == vim-better-default ]]; then
    (cd "$destination" && git apply "$ROOT/scripts/patches/vim-better-default-neovim.patch")
  fi
done <<< "$records"

[[ -d "$ROOT/build/cache/nvim/parser" ]] || { printf 'missing prebuilt parsers; run scripts/build-parsers.sh\n' >&2; exit 1; }
cp -a "$ROOT/build/cache/nvim/parser" "$CACHE_WORK/nvim/parser"

python3 - "$ROOT" <<'PY'
import importlib.util
import json
from pathlib import Path
import sys

root = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("manifest", root / "scripts/lib/manifest.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
plugins = module.load(root / "manifest/plugins.yaml", "plugins")["plugins"]
expected = {item["name"]: item["commit"] for item in plugins if item["kind"] == "nvim"}
lock = json.loads((root / "configs/nvim/lazy-lock.json").read_text())
actual = {name: item["commit"] for name, item in lock.items()}
if actual != expected:
    raise SystemExit(f"lazy-lock.json does not match plugins.yaml: {actual} != {expected}")
PY

rm -rf -- "$ROOT/build/config" "$ROOT/build/cache"
mv -- "$WORK" "$ROOT/build/config"
mv -- "$CACHE_WORK" "$ROOT/build/cache"
trap - EXIT
printf 'shell config ready: %s\n' "$ROOT/build/config"
