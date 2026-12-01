#!/bin/bash
set -u

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
ln -sfn /proc/self/fd /dev/fd
ln -sfn /proc/self/fd/0 /dev/stdin
ln -sfn /proc/self/fd/1 /dev/stdout
ln -sfn /proc/self/fd/2 /dev/stderr
mkdir -p /dev/pts /tmp /run
mount -t devpts devpts /dev/pts
mount -t tmpfs tmpfs /tmp
chmod 1777 /tmp
mount -o remount,rw /

VERSION=$(cat /usr/local/share/dev-terminal-vm-version)
PACKAGE_VERSION=$(cat /usr/local/share/dev-terminal-package-version)
rm -rf /home/test
mkdir -p /home/test
chown 1000:1000 /home/test
printf 'DEV_TERMINAL_VM_NETLINKS'
for interface in /sys/class/net/*; do printf ' %s' "${interface##*/}"; done
printf '\n'

setpriv --reuid=1000 --regid=1000 --clear-groups \
  env -i HOME=/home/test USER=test LOGNAME=test \
  PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  TERM=xterm-256color LC_ALL=C DEV_TERMINAL_NO_STRACE=1 \
  DEV_TERMINAL_EXPECTED_PACKAGE_VERSION="$PACKAGE_VERSION" \
  http_proxy=http://127.0.0.1:1 https_proxy=http://127.0.0.1:1 \
  HTTP_PROXY=http://127.0.0.1:1 HTTPS_PROXY=http://127.0.0.1:1 \
  /bin/bash --noprofile --norc /src/tests/test_release_guest.sh "$VERSION"
status=$?
if ((status == 0)) && [[ -f /home/test/.release-tests-passed ]]; then
  printf 'DEV_TERMINAL_VM_PASS Ubuntu %s\n' "$VERSION"
else
  printf 'DEV_TERMINAL_VM_FAIL Ubuntu %s status=%s\n' "$VERSION" "$status"
fi
sync
printf 1 > /proc/sys/kernel/sysrq
printf o > /proc/sysrq-trigger
exec sleep infinity
