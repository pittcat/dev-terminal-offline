#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${1:?usage: test_qemu.sh 22.04|24.04}
[[ $VERSION == 22.04 || $VERSION == 24.04 ]] || { printf 'unsupported Ubuntu version: %s\n' "$VERSION" >&2; exit 1; }
source "$ROOT/versions.env"
KERNEL_RELEASE=${DEV_TERMINAL_TEST_KERNEL:-$(uname -r)}
QEMU_ROOT="$ROOT/.cache/qemu-test/root"
QEMU="$QEMU_ROOT/usr/bin/qemu-system-x86_64"
KERNEL="$QEMU_ROOT/boot/vmlinuz-$KERNEL_RELEASE"
ROOTFS="$ROOT/build/test-rootfs/$VERSION"
STAGING="$ROOT/build/vm-rootfs/$VERSION"
IMAGE="$ROOT/build/vm-images/ubuntu-$VERSION.img"
LOG="$ROOT/build/test-results/qemu-ubuntu-$VERSION.log"
ARCHIVE="dev-terminal-offline-v${DEV_TERMINAL_VERSION}-${DEV_TERMINAL_PLATFORM}.tar.gz"

for path in "$QEMU" "$KERNEL" "$ROOTFS/etc/os-release" "$ROOT/release/$ARCHIVE" "$ROOT/release/SHA256SUMS" "$ROOT/release/release-notes.md"; do
  [[ -f $path || -x $path ]] || { printf 'missing QEMU test input: %s; run make prepare-qemu\n' "$path" >&2; exit 1; }
done
for tool in cp fakeroot mkfs.ext4 timeout tee grep truncate; do command -v "$tool" >/dev/null 2>&1 || { printf 'required host test tool is missing: %s\n' "$tool" >&2; exit 1; }; done

rm -rf -- "$STAGING"
mkdir -p "$(dirname "$STAGING")" "$(dirname "$IMAGE")" "$(dirname "$LOG")"
cp -a "$ROOTFS" "$STAGING"
rm -rf -- "$STAGING/home/test"
mkdir -p "$STAGING/home/test" "$STAGING/src/tests" "$STAGING/release" "$STAGING/usr/local/share"
cp -- "$ROOT/tests/test_release_guest.sh" "$ROOT/tests/test_zsh.sh" "$ROOT/tests/test_nvim.sh" "$STAGING/src/tests/"
cp -- "$ROOT/tests/vm_init.sh" "$STAGING/usr/local/sbin/dev-terminal-vm-init"
cp -- "$ROOT/release/$ARCHIVE" "$ROOT/release/SHA256SUMS" "$ROOT/release/release-notes.md" "$STAGING/release/"
if [[ -f $ROOT/release/TEST_REPORT.md ]]; then
  cp -- "$ROOT/release/TEST_REPORT.md" "$STAGING/release/"
fi
printf '%s\n' "$VERSION" > "$STAGING/usr/local/share/dev-terminal-vm-version"
printf '%s\n' "$DEV_TERMINAL_VERSION" > "$STAGING/usr/local/share/dev-terminal-package-version"
chmod 755 "$STAGING/usr/local/sbin/dev-terminal-vm-init"
rm -f -- "$IMAGE" "$LOG"
truncate -s 3G "$IMAGE"
fakeroot mkfs.ext4 -q -F -d "$STAGING" "$IMAGE"

timeout --signal=TERM --kill-after=10 600 env \
  LD_LIBRARY_PATH="$QEMU_ROOT/usr/lib/x86_64-linux-gnu:$QEMU_ROOT/lib/x86_64-linux-gnu" \
  QEMU_MODULE_DIR="$QEMU_ROOT/usr/lib/x86_64-linux-gnu/qemu" \
  "$QEMU" -L "$QEMU_ROOT/usr/share/qemu" -bios "$QEMU_ROOT/usr/share/seabios/bios-256k.bin" \
  -display none -serial stdio -monitor none -vga none -no-reboot \
  -m 1024 -smp 2 -cpu max -nic none \
  -drive "file=$IMAGE,format=raw,if=virtio" \
  -kernel "$KERNEL" \
  -append "root=/dev/vda rw console=ttyS0 init=/usr/local/sbin/dev-terminal-vm-init panic=-1" \
  2>&1 | tee "$LOG"

cr=$'\r'
grep -qE "^DEV_TERMINAL_VM_NETLINKS lo${cr}?$" "$LOG"
grep -qE "^DEV_TERMINAL_VM_PASS Ubuntu $VERSION${cr}?$" "$LOG"
printf 'Ubuntu %s passed full release tests in a QEMU guest with no network device\n' "$VERSION"
