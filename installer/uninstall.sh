#!/usr/bin/env bash
set -euo pipefail
PACKAGE_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$PACKAGE_ROOT/versions.env"
# shellcheck source=/dev/null
source "$PACKAGE_ROOT/installer/lib/common.sh"
setup_paths
setup_logging uninstall
((EUID != 0)) || die 'run uninstall as the original normal user, not sudo'

if [[ ! -L $CURRENT_LINK && ! -f $INSTALL_MANIFEST && ! -d $OPT_ROOT ]]; then
  info 'no installation found; nothing to do'
  exit 0
fi

backup_dir="$STATE_ROOT/backups/uninstall-$(date -u +%Y%m%dT%H%M%SZ)-$$"
mkdir -p "$backup_dir"
if [[ -e $CONFIG_ROOT || -L $CONFIG_ROOT ]]; then
  mv "$CONFIG_ROOT" "$backup_dir/config"
  info "project configuration preserved at $backup_dir/config"
fi
if [[ -f $INSTALL_MANIFEST ]]; then mv "$INSTALL_MANIFEST" "$backup_dir/install-manifest.json"; fi

for name in "${LAUNCHERS[@]}"; do
  if is_our_launcher "$name"; then
    rm -f -- "$BIN_DIR/$name"
  elif [[ -e $BIN_DIR/$name || -L $BIN_DIR/$name ]]; then
    info "preserving unrelated launcher: $BIN_DIR/$name"
  fi
done
if [[ -L $CURRENT_LINK ]]; then rm -f -- "$CURRENT_LINK"; fi

shopt -s nullglob
for marker in "$OPT_ROOT"/*/.dev-terminal-version; do
  version_dir=$(dirname "$marker")
  [[ -f $version_dir/runtime/bin/nvim && -d $version_dir/config ]] || die "ownership validation failed: $version_dir"
  rm -rf -- "$version_dir"
done
shopt -u nullglob
rmdir "$OPT_ROOT" 2>/dev/null || true
info 'installed versions and project launchers removed; user data, history and backups preserved'
