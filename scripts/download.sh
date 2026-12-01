#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
DOWNLOAD_DIR=${DEV_TERMINAL_DOWNLOAD_DIR:-"$ROOT/.cache/downloads"}
mkdir -p "$DOWNLOAD_DIR"

for tool in curl python3 sha256sum; do
  command -v "$tool" >/dev/null 2>&1 || { printf 'missing build tool: %s\n' "$tool" >&2; exit 1; }
done

records=$(python3 "$ROOT/scripts/lib/manifest.py" components tsv name version asset url sha256 kind)
declare -A wanted=()
for name in "$@"; do
  wanted["$name"]=1
done
seen=0

verify() {
  local expected=$1 path=$2
  printf '%s  %s\n' "$expected" "$path" | sha256sum --check --status
}

while IFS=$'\t' read -r name version asset url expected kind; do
  if ((${#wanted[@]} > 0)) && [[ -z ${wanted["$name"]:-} ]]; then
    continue
  fi
  seen=$((seen + 1))
  destination="$DOWNLOAD_DIR/$asset"
  partial="$destination.part"
  if [[ -f "$destination" ]]; then
    if verify "$expected" "$destination"; then
      printf 'cached  %-12s %s\n' "$name" "$version"
      continue
    fi
    printf 'discarding checksum-mismatched cache: %s\n' "$destination" >&2
    rm -f -- "$destination"
  fi
  printf 'download %-12s %s\n' "$name" "$version"
  if ! curl --fail --location --proto '=https' --tlsv1.2 --retry 3 --retry-delay 2 --continue-at - --output "$partial" "$url"; then
    printf 'download failed for %s; partial data retained at %s\n' "$name" "$partial" >&2
    exit 1
  fi
  if ! verify "$expected" "$partial"; then
    printf 'SHA256 mismatch for %s\nexpected: %s\nactual:   ' "$name" "$expected" >&2
    sha256sum "$partial" | cut -d' ' -f1 >&2
    exit 1
  fi
  mv -- "$partial" "$destination"
  printf 'verified %-12s %s\n' "$name" "$expected"
done <<< "$records"

if ((seen == 0)); then
  printf 'no matching component; available names are in manifest/components.yaml\n' >&2
  exit 1
fi
if ((${#wanted[@]} > 0)) && ((seen != ${#wanted[@]})); then
  printf 'one or more requested components do not exist\n' >&2
  exit 1
fi
