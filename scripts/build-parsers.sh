#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
SOURCE_CACHE=${DEV_TERMINAL_PARSER_SOURCE_DIR:-"$ROOT/.cache/parsers"}
OUTPUT="$ROOT/build/cache/nvim/parser"
WORK="$ROOT/build/parsers.work"
command -v cc >/dev/null 2>&1 || { printf 'a C compiler is required only on the build machine\n' >&2; exit 1; }

rm -rf -- "$WORK"
mkdir -p "$WORK/parser"
trap 'rm -rf -- "$WORK"' EXIT

records=$(python3 "$ROOT/scripts/lib/manifest.py" parsers tsv name language commit location)
while IFS=$'\t' read -r name language commit location; do
  checkout="$SOURCE_CACHE/$name"
  [[ -d "$checkout/.git" ]] || { printf 'missing parser source: %s; run scripts/download-parsers.sh\n' "$name" >&2; exit 1; }
  [[ $(git -C "$checkout" rev-parse HEAD) == "$commit" ]] || { printf 'parser pin mismatch: %s\n' "$name" >&2; exit 1; }
  repository_dir="$WORK/source/$language"
  mkdir -p "$repository_dir"
  git -C "$checkout" archive "$commit" | tar -x -C "$repository_dir"
  source_dir="$repository_dir/$location"
  sources=("$source_dir/src/parser.c")
  [[ ! -f "$source_dir/src/scanner.c" ]] || sources+=("$source_dir/src/scanner.c")
  [[ ! -f "$source_dir/src/scanner.cc" ]] || sources+=("$source_dir/src/scanner.cc")
  cc -O2 -fPIC -shared -I"$source_dir/src" "${sources[@]}" -o "$WORK/parser/$language.so"
  printf 'built parser: %s\n' "$language"
done <<< "$records"

rm -rf -- "$OUTPUT"
mkdir -p "$(dirname "$OUTPUT")"
mv -- "$WORK/parser" "$OUTPUT"
printf 'Treesitter parsers ready: %s\n' "$OUTPUT"
