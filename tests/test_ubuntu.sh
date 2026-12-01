#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=${1:?usage: test_ubuntu.sh 22.04|24.04}
[[ $VERSION == 22.04 || $VERSION == 24.04 ]] || { printf 'unsupported Ubuntu version: %s\n' "$VERSION" >&2; exit 1; }
# shellcheck source=/dev/null
source "$ROOT/versions.env"
PROOT=${PROOT_BIN:-"$ROOT/.cache/test-tools/proot-src/src/proot"}
ROOTFS=${DEV_TERMINAL_TEST_ROOTFS:-"$ROOT/build/test-rootfs/$VERSION"}
ARCHIVE="$ROOT/release/dev-terminal-offline-v${DEV_TERMINAL_VERSION}-${DEV_TERMINAL_PLATFORM}.tar.gz"
RESULTS="$ROOT/build/test-results"
LOG="$RESULTS/ubuntu-$VERSION.log"

[[ -x $PROOT ]] || { printf 'proot 5.5 is required; run make prepare-ubuntu\n' >&2; exit 1; }
[[ -f $ROOTFS/etc/os-release && -x $ROOTFS/usr/bin/git ]] || { printf 'Ubuntu %s rootfs is not prepared; run make prepare-ubuntu\n' "$VERSION" >&2; exit 1; }
[[ -f $ARCHIVE ]] || { printf 'release archive is missing; run make package\n' >&2; exit 1; }
for tool in tee; do command -v "$tool" >/dev/null 2>&1 || { printf 'required host test tool is missing: %s\n' "$tool" >&2; exit 1; }; done
mkdir -p "$RESULTS"
rm -rf -- "$ROOTFS/home/test"
mkdir -p "$ROOTFS/home/test"
rm -f -- "$LOG"

env -i PATH=/usr/bin:/bin LD_LIBRARY_PATH="$ROOT/.cache/test-tools/root/usr/lib/x86_64-linux-gnu" PROOT_NO_SECCOMP=1 \
  "$PROOT" -R "$ROOTFS" -b "$ROOT:/src" -b "$ROOT/release:/release" -w /home/test \
  /usr/bin/env -i HOME=/home/test USER=test LOGNAME=test \
  PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin TERM=xterm-256color LC_ALL=C DEV_TERMINAL_NO_STRACE=1 \
  DEV_TERMINAL_EXPECTED_PACKAGE_VERSION="$DEV_TERMINAL_VERSION" \
  http_proxy=http://127.0.0.1:1 https_proxy=http://127.0.0.1:1 \
  HTTP_PROXY=http://127.0.0.1:1 HTTPS_PROXY=http://127.0.0.1:1 \
  /bin/bash --noprofile --norc /src/tests/test_release_guest.sh "$VERSION" 2>&1 | tee "$LOG"

[[ -f $ROOTFS/home/test/.release-tests-passed ]] || { printf 'Ubuntu %s guest tests did not complete successfully\n' "$VERSION" >&2; exit 1; }
printf 'Ubuntu %s offline release tests passed with unreachable network proxies\n' "$VERSION"
