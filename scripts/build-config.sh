#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
SOURCE_CACHE=${DEV_TERMINAL_PLUGIN_SOURCE_DIR:-"$ROOT/.cache/plugins"}
WORK="$ROOT/build/config.work"
CACHE_WORK="$ROOT/build/cache.work"

rm -rf -- "$WORK" "$CACHE_WORK"
mkdir -p "$WORK" "$CACHE_WORK/zsh/plugins"
trap 'rm -rf -- "$WORK" "$CACHE_WORK"' EXIT

cp -a "$ROOT/configs/zsh" "$WORK/zsh"
mkdir -p "$WORK/fzf"
cp -a "$ROOT/configs/fzf/fzf.zsh" "$WORK/fzf/fzf.zsh"
cp -a "$SOURCE_CACHE/fzf/shell/key-bindings.zsh" "$WORK/fzf/key-bindings.zsh"
cp -a "$SOURCE_CACHE/fzf/shell/completion.zsh" "$WORK/fzf/completion.zsh"

records=$(python3 "$ROOT/scripts/lib/manifest.py" plugins tsv name kind commit)
while IFS=$'\t' read -r name kind commit; do
  [[ "$kind" == zsh ]] || continue
  source="$SOURCE_CACHE/$name"
  [[ -d "$source/.git" ]] || { printf 'missing pinned plugin source: %s; run scripts/download-plugins.sh zsh\n' "$name" >&2; exit 1; }
  [[ $(git -C "$source" rev-parse HEAD) == "$commit" ]] || { printf 'plugin pin mismatch: %s\n' "$name" >&2; exit 1; }
  mkdir -p "$CACHE_WORK/zsh/plugins/$name"
  git -C "$source" archive "$commit" | tar -x -C "$CACHE_WORK/zsh/plugins/$name"
done <<< "$records"

rm -rf -- "$ROOT/build/config" "$ROOT/build/cache"
mv -- "$WORK" "$ROOT/build/config"
mv -- "$CACHE_WORK" "$ROOT/build/cache"
trap - EXIT
printf 'shell config ready: %s\n' "$ROOT/build/config"
