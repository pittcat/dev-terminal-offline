#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
PLUGIN_CACHE=${DEV_TERMINAL_PLUGIN_SOURCE_DIR:-"$ROOT/.cache/plugins"}
KIND=${1:-all}
case "$KIND" in all|zsh|fzf|nvim) ;; *) printf 'usage: %s [all|zsh|fzf|nvim]\n' "$0" >&2; exit 2 ;; esac
command -v git >/dev/null 2>&1 || { printf 'git is required only on the online build machine\n' >&2; exit 1; }
mkdir -p "$PLUGIN_CACHE"

records=$(python3 "$ROOT/scripts/lib/manifest.py" plugins tsv name kind version repository commit)
selected=0
while IFS=$'\t' read -r name kind version repository commit; do
  if [[ "$KIND" != all ]]; then
    if [[ "$KIND" == nvim ]]; then
      [[ "$kind" == nvim || "$kind" == nvim-config ]] || continue
    else
      [[ "$kind" == "$KIND" ]] || continue
    fi
  fi
  selected=$((selected + 1))
  destination="$PLUGIN_CACHE/$name"
  if [[ -d "$destination/.git" ]]; then
    actual=$(git -C "$destination" rev-parse HEAD)
    [[ "$actual" == "$commit" ]] || { printf 'cached %s is %s, expected %s; remove it explicitly to change pins\n' "$name" "$actual" "$commit" >&2; exit 1; }
    [[ -z $(git -C "$destination" status --porcelain) ]] || { printf 'cached plugin has local changes: %s\n' "$destination" >&2; exit 1; }
    printf 'cached  %-24s %s\n' "$name" "$commit"
    continue
  fi
  [[ ! -e "$destination" ]] || { printf 'plugin cache is not a Git checkout: %s\n' "$destination" >&2; exit 1; }
  temporary="$PLUGIN_CACHE/.$name.fetch"
  rm -rf -- "$temporary"
  git init --quiet "$temporary"
  git -C "$temporary" remote add origin "$repository"
  if ! git -C "$temporary" -c advice.detachedHead=false fetch --quiet --depth 1 origin "$commit"; then
    rm -rf -- "$temporary"
    printf 'failed to fetch %s at pinned commit %s\n' "$name" "$commit" >&2
    exit 1
  fi
  git -C "$temporary" -c advice.detachedHead=false checkout --quiet --detach FETCH_HEAD
  actual=$(git -C "$temporary" rev-parse HEAD)
  [[ "$actual" == "$commit" ]] || { printf 'commit verification failed for %s\n' "$name" >&2; exit 1; }
  mv -- "$temporary" "$destination"
  printf 'fetched %-24s %s (%s)\n' "$name" "$commit" "$version"
done <<< "$records"
((selected > 0)) || { printf 'no plugins selected\n' >&2; exit 1; }
