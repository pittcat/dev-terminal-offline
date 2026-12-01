version_at_least() {
  local actual=$1 minimum=$2 actual_major actual_minor minimum_major minimum_minor
  IFS=. read -r actual_major actual_minor _ <<< "$actual"
  IFS=. read -r minimum_major minimum_minor _ <<< "$minimum"
  ((10#$actual_major > 10#$minimum_major || (10#$actual_major == 10#$minimum_major && 10#$actual_minor >= 10#$minimum_minor)))
}

detect_system() {
  ((EUID != 0)) || die 'run as a normal user; sudo is neither needed nor supported'
  [[ $(uname -m) == x86_64 ]] || die "unsupported CPU architecture: $(uname -m)"

  local os_release=${DEV_TERMINAL_OS_RELEASE:-/etc/os-release}
  [[ -r $os_release ]] || die "cannot read operating system identity: $os_release"
  local ID= VERSION_ID=
  # shellcheck disable=SC1090
  source "$os_release"
  [[ $ID == ubuntu ]] || die "unsupported operating system: ${ID:-unknown}; Ubuntu is required"
  [[ " $DEV_TERMINAL_SUPPORTED_UBUNTU " == *" $VERSION_ID "* ]] || die "unsupported Ubuntu version: ${VERSION_ID:-unknown}"

  local glibc
  glibc=$(getconf GNU_LIBC_VERSION) || die 'glibc detection failed'
  glibc=${glibc##* }
  version_at_least "$glibc" "$MIN_GLIBC_VERSION" || die "glibc $glibc is older than required $MIN_GLIBC_VERSION"

  local command_name
  for command_name in bash tar cp mv ln readlink mkdir chmod rm date tee getconf ldd sha256sum; do
    command -v "$command_name" >/dev/null 2>&1 || die "required system command is missing: $command_name"
  done
  info "platform: Ubuntu $VERSION_ID x86_64, glibc $glibc"
}

check_payload() {
  local path
  for path in runtime/bin runtime/lib runtime/share config/zsh config/nvim config/fzf cache/zsh cache/nvim installer versions.env; do
    [[ -e "$PACKAGE_ROOT/$path" ]] || die "package payload is incomplete: $path"
  done
  for path in install.sh uninstall.sh upgrade.sh check.sh installer/install.sh installer/check.sh; do
    [[ -x "$PACKAGE_ROOT/$path" ]] || die "package script is missing or not executable: $path"
  done
  if [[ -f $PACKAGE_ROOT/SHA256SUMS ]]; then
    (cd "$PACKAGE_ROOT" && sha256sum --quiet -c SHA256SUMS) || die 'package SHA256 verification failed'
  fi
}

prepare_install_paths() {
  mkdir -p "$OPT_ROOT" "$BIN_DIR" "$STATE_ROOT/backups" "$(dirname "$CONFIG_ROOT")" || die 'cannot create user installation directories'
  [[ -w $OPT_ROOT && -w $BIN_DIR && -w $STATE_ROOT ]] || die 'installation or state directory is not writable'
  [[ ! -e $CURRENT_LINK || -L $CURRENT_LINK ]] || die "current exists but is not a symlink: $CURRENT_LINK"
  if [[ -e $VERSION_DIR && ! -f $VERSION_DIR/.dev-terminal-version ]]; then
    die "version path exists without a DevTerminal ownership marker: $VERSION_DIR"
  fi
  check_launcher_conflicts
}

verify_library_dependencies() {
  local root=$1 binary output
  for binary in zsh nvim; do
    output=$(ldd "$root/runtime/bin/$binary" 2>&1) || die "ldd failed for $binary: $output"
    [[ $output != *'not found'* ]] || die "missing system library for $binary: $output"
  done
}
