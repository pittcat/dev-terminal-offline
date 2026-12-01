#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
CACHE="$ROOT/.cache/ubuntu-base"
TOOLS="$ROOT/.cache/test-tools"
PROOT_SOURCE="$TOOLS/proot-src"
PROOT="$PROOT_SOURCE/src/proot"
PROOT_COMMIT=25dc6a3134891f98a79f57ce1c2c1b23ff15cad1
VERSIONS=("$@")
if ((${#VERSIONS[@]} == 0)); then VERSIONS=(22.04 24.04); fi

for tool in curl sha256sum tar git gcc make pkg-config apt-get dpkg-deb; do
  command -v "$tool" >/dev/null 2>&1 || { printf 'required preparation tool is missing: %s\n' "$tool" >&2; exit 1; }
done
mkdir -p "$CACHE" "$TOOLS/debs" "$TOOLS/root"

if [[ ! -x $PROOT ]]; then
  if [[ ! -d $PROOT_SOURCE/.git ]]; then
    rm -rf -- "$PROOT_SOURCE"
    git init --quiet "$PROOT_SOURCE"
    git -C "$PROOT_SOURCE" remote add origin https://github.com/proot-me/proot.git
  fi
  if ! git -C "$PROOT_SOURCE" cat-file -e "$PROOT_COMMIT^{commit}" 2>/dev/null; then
    git -C "$PROOT_SOURCE" fetch --quiet --depth 1 origin "$PROOT_COMMIT"
  fi
  git -C "$PROOT_SOURCE" checkout --quiet --detach "$PROOT_COMMIT"
  if [[ ! -f $TOOLS/root/usr/lib/x86_64-linux-gnu/pkgconfig/talloc.pc ]]; then
    (
      cd "$TOOLS/debs"
      apt-get download libtalloc2 libtalloc-dev
    )
    for package in "$TOOLS"/debs/libtalloc2_*.deb "$TOOLS"/debs/libtalloc-dev_*.deb; do
      dpkg-deb -x "$package" "$TOOLS/root"
    done
  fi
  export PKG_CONFIG_PATH="$TOOLS/root/usr/lib/x86_64-linux-gnu/pkgconfig"
  export PKG_CONFIG_SYSROOT_DIR="$TOOLS/root"
  make -C "$PROOT_SOURCE/src" WITHOUT_PYTHON=1 loader.elf build.h proot -j2
fi

for version in "${VERSIONS[@]}"; do
  case $version in
    22.04)
      asset=ubuntu-base-22.04.5-base-amd64.tar.gz
      digest=242cd8898b33ea806ef5f13b1076ed7c76f9f989d18384452f7166692438ff1a
      url=https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/$asset
      ;;
    24.04)
      asset=ubuntu-base-24.04.5-base-amd64.tar.gz
      digest=e77b6f10c2590cef872b33ee9f635a0e3fd1f57fb074c0e52b5c7f56147a0c86
      url=https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release/$asset
      ;;
    *) printf 'unsupported test Ubuntu version: %s\n' "$version" >&2; exit 1 ;;
  esac
  if [[ ! -f $CACHE/$asset ]]; then
    curl --fail --silent --show-error --location "$url" --output "$CACHE/$asset"
  fi
  printf '%s  %s\n' "$digest" "$CACHE/$asset" | sha256sum --quiet -c -
  rootfs="$ROOT/build/test-rootfs/$version"
  if [[ ! -f $rootfs/etc/os-release ]]; then
    rm -rf -- "$rootfs"
    mkdir -p "$rootfs"
    tar -xzf "$CACHE/$asset" -C "$rootfs" --no-same-owner --delay-directory-restore
  fi
  if [[ ! -x $rootfs/usr/bin/git || ! -x $rootfs/usr/bin/script ]]; then
    mirror=${DEV_TERMINAL_TEST_APT_MIRROR:-https://archive.ubuntu.com/ubuntu}
    if [[ $version == 22.04 ]]; then sources=/etc/apt/sources.list; else sources=/etc/apt/sources.list.d/ubuntu.sources; fi
    env -i PATH=/usr/bin:/bin LD_LIBRARY_PATH="$TOOLS/root/usr/lib/x86_64-linux-gnu" PROOT_NO_SECCOMP=1 \
      "$PROOT" -0 -R "$rootfs" /usr/bin/env -i HOME=/root PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C \
      /bin/bash -c 'sed -i -e "s|https\?://archive.ubuntu.com/ubuntu|$1|g" -e "s|https\?://security.ubuntu.com/ubuntu|$1|g" "$2"' _ "$mirror" "$sources"
    apt_options=(
      -o "Dir::Etc::sourcelist=$rootfs$sources"
      -o 'Dir::Etc::sourceparts=-'
      -o "Dir::Etc::trusted=$rootfs/usr/share/keyrings/ubuntu-archive-keyring.gpg"
      -o 'Dir::Etc::trustedparts=-'
      -o "Dir::State::status=$rootfs/var/lib/dpkg/status"
      -o "Dir::State::lists=$rootfs/var/lib/apt/lists"
      -o "Dir::Cache=$rootfs/var/cache/apt"
      -o "Dir::Cache::archives=$rootfs/var/cache/apt/archives"
      -o "APT::Sandbox::User=$(id -un)"
    )
    apt-get "${apt_options[@]}" update -qq
    apt-get "${apt_options[@]}" install --download-only --no-install-recommends -y -qq git util-linux
    env -i PATH=/usr/bin:/bin LD_LIBRARY_PATH="$TOOLS/root/usr/lib/x86_64-linux-gnu" PROOT_NO_SECCOMP=1 \
      "$PROOT" -0 -R "$rootfs" /usr/bin/env -i HOME=/root \
      PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C DEBIAN_FRONTEND=noninteractive \
      /bin/bash -c 'dpkg -i /var/cache/apt/archives/*.deb >/tmp/dev-terminal-dpkg.log 2>&1 || { cat /tmp/dev-terminal-dpkg.log; exit 1; }'
  fi
  mkdir -p "$rootfs/home/test"
  printf 'Ubuntu %s test rootfs ready: %s\n' "$version" "$rootfs"
done
