#!/usr/bin/env bash
set -Eeuo pipefail
PACKAGE_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$PACKAGE_ROOT/versions.env"
for library in common detect backup runtime config rollback; do
  # shellcheck source=/dev/null
  source "$PACKAGE_ROOT/installer/lib/$library.sh"
done

MODE=install
if [[ ${1:-} == --upgrade ]]; then MODE=upgrade; shift; fi
(($# == 0)) || die "usage: $0"
setup_paths
setup_logging "$MODE"
detect_system
check_payload
prepare_install_paths

if complete_installation_exists; then
  verify_installed_root "$VERSION_DIR" "$CONFIG_ROOT"
  info "$PROJECT_VERSION is already installed and verified"
  exit 0
fi

TRANSACTION_ACTIVE=0
NEW_VERSION=0
HAD_CURRENT=0
PREVIOUS_CURRENT=
STAGING_DIR=
BACKUP_DIR=
CONFIG_BACKUP=
MANIFEST_BACKUP=

finish_install() {
  local status=$?
  if [[ -n $STAGING_DIR && -d $STAGING_DIR ]]; then rm -rf -- "$STAGING_DIR"; fi
  if ((status != 0 && TRANSACTION_ACTIVE)); then rollback_install; fi
  if ((status != 0)); then printf '[dev-terminal] installation failed; see %s\n' "$LOG_FILE" >&2; fi
  return "$status"
}
trap finish_install EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if [[ -L $CURRENT_LINK ]]; then
  HAD_CURRENT=1
  PREVIOUS_CURRENT=$(readlink "$CURRENT_LINK")
fi

if [[ ! -d $VERSION_DIR ]]; then
  STAGING_DIR="$OPT_ROOT/.$PROJECT_VERSION.install.$$"
  [[ ! -e $STAGING_DIR ]] || die "temporary installation path already exists: $STAGING_DIR"
  copy_payload "$STAGING_DIR"
  generate_launchers "$STAGING_DIR"
  verify_installed_root "$STAGING_DIR" "$STAGING_DIR/config"
else
  verify_installed_root "$VERSION_DIR" "$VERSION_DIR/config"
fi

begin_backup "$MODE"
TRANSACTION_ACTIVE=1
backup_config
backup_launchers
backup_manifest

if [[ -n $STAGING_DIR ]]; then
  mv "$STAGING_DIR" "$VERSION_DIR"
  NEW_VERSION=1
fi
switch_current
deploy_config
create_launcher_links
write_install_manifest
verify_library_dependencies "$VERSION_DIR"
"$VERSION_DIR/check.sh" --root "$VERSION_DIR" --config "$CONFIG_ROOT"
TRANSACTION_ACTIVE=0
discard_ephemeral_backups
info "$PROJECT_VERSION installed successfully; run devzsh or devnvim"
