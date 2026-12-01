#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
PARSER_CACHE=${DEV_TERMINAL_PARSER_SOURCE_DIR:-"$ROOT/.cache/parsers"}
command -v git >/dev/null 2>&1 || { printf 'git is required only on the online build machine\n' >&2; exit 1; }
mkdir -p "$PARSER_CACHE"

records=$(python3 "$ROOT/scripts/lib/manifest.py" parsers tsv name language repository commit)
while IFS=$'\t' read -r name language repository commit; do
  destination="$PARSER_CACHE/$name"
  if [[ -d "$destination/.git" ]]; then
    actual=$(git -C "$destination" rev-parse HEAD)
    [[ "$actual" == "$commit" ]] || { printf 'cached %s is %s, expected %s; checkout the new pin explicitly\n' "$name" "$actual" "$commit" >&2; exit 1; }
    [[ -z $(git -C "$destination" status --porcelain) ]] || { printf 'cached parser has local changes: %s\n' "$destination" >&2; exit 1; }
    printf 'cached  %-24s %s\n' "$language" "$commit"
    continue
  fi
  [[ ! -e "$destination" ]] || { printf 'parser cache is not a Git checkout: %s\n' "$destination" >&2; exit 1; }
  temporary="$PARSER_CACHE/.$name.fetch"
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
  printf 'fetched %-24s %s\n' "$language" "$commit"
done <<< "$records"
