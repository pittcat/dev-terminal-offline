begin_backup() {
  local action=$1
  BACKUP_DIR="$STATE_ROOT/backups/$action-$(date -u +%Y%m%dT%H%M%SZ)-$$"
  mkdir -p "$BACKUP_DIR"
}

backup_config() {
  CONFIG_BACKUP=
  if [[ -e $CONFIG_ROOT || -L $CONFIG_ROOT ]]; then
    mv "$CONFIG_ROOT" "$BACKUP_DIR/config"
    CONFIG_BACKUP="$BACKUP_DIR/config"
  fi
}

backup_launchers() {
  mkdir -p "$BACKUP_DIR/launchers"
  local name
  for name in "${LAUNCHERS[@]}"; do
    if is_our_launcher "$name"; then
      mv "$BIN_DIR/$name" "$BACKUP_DIR/launchers/$name"
    fi
  done
}

backup_manifest() {
  MANIFEST_BACKUP=
  if [[ -f $INSTALL_MANIFEST ]]; then
    mv "$INSTALL_MANIFEST" "$BACKUP_DIR/install-manifest.json"
    MANIFEST_BACKUP="$BACKUP_DIR/install-manifest.json"
  fi
}

discard_ephemeral_backups() {
  rm -rf -- "$BACKUP_DIR/launchers"
  rmdir "$BACKUP_DIR" 2>/dev/null || true
}
