#!/usr/bin/env bash
set -euo pipefail
PACKAGE_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$PACKAGE_ROOT/versions.env"
# shellcheck source=/dev/null
source "$PACKAGE_ROOT/installer/lib/common.sh"
setup_paths
[[ -L $CURRENT_LINK && -f $INSTALL_MANIFEST ]] || die 'no existing installation found; run install.sh first'
exec "$PACKAGE_ROOT/installer/install.sh" --upgrade
