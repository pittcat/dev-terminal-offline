PROJECT_NAME=dev-terminal-offline
PROJECT_VERSION="v${DEV_TERMINAL_VERSION:?}"
MIN_GLIBC_VERSION="$DEV_TERMINAL_MIN_GLIBC"
LAUNCHERS=(devzsh devnvim devfzf dev-terminal-check)

info() { printf '[dev-terminal] %s\n' "$*"; }
die() { printf '[dev-terminal] ERROR: %s\n' "$*" >&2; exit 1; }

setup_paths() {
  [[ -n ${HOME:-} && $HOME != / ]] || die 'HOME must be a non-root user directory'
  XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-"$HOME/.config"}
  XDG_STATE_HOME=${XDG_STATE_HOME:-"$HOME/.local/state"}
  OPT_ROOT=${DEV_TERMINAL_OPT_DIR:-"$HOME/.local/opt/dev-terminal"}
  BIN_DIR=${DEV_TERMINAL_BIN_DIR:-"$HOME/.local/bin"}
  CONFIG_ROOT=${DEV_TERMINAL_CONFIG_DIR:-"$XDG_CONFIG_HOME/dev-terminal"}
  STATE_ROOT=${DEV_TERMINAL_STATE_DIR:-"$XDG_STATE_HOME/dev-terminal"}
  CURRENT_LINK="$OPT_ROOT/current"
  VERSION_DIR="$OPT_ROOT/$PROJECT_VERSION"
  INSTALL_MANIFEST="$STATE_ROOT/install-manifest.json"
}

setup_logging() {
  local action=$1
  mkdir -p "$STATE_ROOT/logs" || die "cannot create log directory: $STATE_ROOT/logs"
  LOG_FILE="$STATE_ROOT/logs/$action-$(date -u +%Y%m%dT%H%M%SZ)-$$.log"
  exec > >(tee "$LOG_FILE") 2>&1
  info "log: $LOG_FILE"
}

json_escape() {
  local value=$1
  value=${value//\\/\\\\}
  value=${value//\"/\\\"}
  value=${value//$'\n'/\\n}
  value=${value//$'\r'/\\r}
  value=${value//$'\t'/\\t}
  printf '%s' "$value"
}

write_install_manifest() {
  local temporary="$INSTALL_MANIFEST.tmp.$$"
  mkdir -p "$STATE_ROOT"
  {
    printf '{\n'
    printf '  "project": "%s",\n' "$PROJECT_NAME"
    printf '  "version": "%s",\n' "$(json_escape "$PROJECT_VERSION")"
    printf '  "installed_at": "%s",\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf '  "root": "%s",\n' "$(json_escape "$VERSION_DIR")"
    printf '  "current": "%s",\n' "$(json_escape "$CURRENT_LINK")"
    printf '  "config": "%s",\n' "$(json_escape "$CONFIG_ROOT")"
    printf '  "state": "%s",\n' "$(json_escape "$STATE_ROOT")"
    printf '  "launchers": [\n'
    local index
    for index in "${!LAUNCHERS[@]}"; do
      printf '    "%s"%s\n' "$(json_escape "$BIN_DIR/${LAUNCHERS[$index]}")" "$([[ $index -lt $((${#LAUNCHERS[@]} - 1)) ]] && printf ,)"
    done
    printf '  ]\n}\n'
  } > "$temporary"
  mv -f "$temporary" "$INSTALL_MANIFEST"
}

is_our_launcher() {
  local name=$1
  [[ -L "$BIN_DIR/$name" && $(readlink "$BIN_DIR/$name") == "$CURRENT_LINK/bin/$name" ]]
}

check_launcher_conflicts() {
  local name
  for name in "${LAUNCHERS[@]}"; do
    if [[ (-e "$BIN_DIR/$name" || -L "$BIN_DIR/$name") ]] && ! is_our_launcher "$name"; then
      die "refusing to overwrite unrelated launcher: $BIN_DIR/$name"
    fi
  done
}

current_is_version() {
  [[ -L "$CURRENT_LINK" ]] || return 1
  local target
  target=$(readlink "$CURRENT_LINK")
  [[ $target == "$PROJECT_VERSION" || $target == "$VERSION_DIR" ]]
}

complete_installation_exists() {
  current_is_version || return 1
  [[ -d "$VERSION_DIR" && -f "$VERSION_DIR/.dev-terminal-version" && -d "$CONFIG_ROOT" && -f "$INSTALL_MANIFEST" ]] || return 1
  local name
  for name in "${LAUNCHERS[@]}"; do
    is_our_launcher "$name" || return 1
  done
}
