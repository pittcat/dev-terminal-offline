#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
KERNEL_RELEASE=${DEV_TERMINAL_TEST_KERNEL:-$(uname -r)}
CACHE="$ROOT/.cache/qemu-test"
QEMU_ROOT="$CACHE/root"
QEMU="$QEMU_ROOT/usr/bin/qemu-system-x86_64"
KERNEL="$QEMU_ROOT/boot/vmlinuz-$KERNEL_RELEASE"

for tool in apt-get dpkg-deb; do command -v "$tool" >/dev/null 2>&1 || { printf 'required preparation tool is missing: %s\n' "$tool" >&2; exit 1; }; done
if [[ ! -x $QEMU || ! -f $KERNEL ]]; then
  mkdir -p "$CACHE/debs/partial" "$QEMU_ROOT"
  apt-get -o Debug::NoLocking=1 -o "Dir::Cache=$CACHE" -o "Dir::Cache::archives=$CACHE/debs" \
    --download-only --no-install-recommends -y -qq install qemu-system-x86
  (cd "$CACHE/debs" && apt-get download "linux-image-$KERNEL_RELEASE")
  for package in "$CACHE"/debs/*.deb; do dpkg-deb -x "$package" "$QEMU_ROOT"; done
fi
[[ -x $QEMU && -f $KERNEL ]] || { printf 'QEMU or kernel preparation failed for %s\n' "$KERNEL_RELEASE" >&2; exit 1; }
LD_LIBRARY_PATH="$QEMU_ROOT/usr/lib/x86_64-linux-gnu:$QEMU_ROOT/lib/x86_64-linux-gnu" "$QEMU" --version
printf 'QEMU test tools ready for host kernel %s: %s\n' "$KERNEL_RELEASE" "$QEMU_ROOT"
