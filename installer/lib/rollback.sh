rollback_install() (
  set +e
  info 'installation failed; rolling back'
  local name
  for name in "${LAUNCHERS[@]}"; do
    if is_our_launcher "$name"; then rm -f -- "$BIN_DIR/$name"; fi
    if [[ -e "$BACKUP_DIR/launchers/$name" || -L "$BACKUP_DIR/launchers/$name" ]]; then
      mv "$BACKUP_DIR/launchers/$name" "$BIN_DIR/$name"
    fi
  done

  if [[ -n ${CONFIG_BACKUP:-} ]]; then
    rm -rf -- "$CONFIG_ROOT"
    mv "$CONFIG_BACKUP" "$CONFIG_ROOT"
  elif [[ -d $CONFIG_ROOT ]]; then
    rm -rf -- "$CONFIG_ROOT"
  fi

  if ((HAD_CURRENT)); then
    ln -s "$PREVIOUS_CURRENT" "$OPT_ROOT/.current.rollback.$$"
    mv -Tf "$OPT_ROOT/.current.rollback.$$" "$CURRENT_LINK"
  elif [[ -L $CURRENT_LINK ]]; then
    rm -f -- "$CURRENT_LINK"
  fi

  if [[ -n ${MANIFEST_BACKUP:-} ]]; then
    mv "$MANIFEST_BACKUP" "$INSTALL_MANIFEST"
  else
    rm -f -- "$INSTALL_MANIFEST"
  fi
  if ((NEW_VERSION)) && [[ -f $VERSION_DIR/.dev-terminal-version ]]; then
    rm -rf -- "$VERSION_DIR"
  fi
  info "rollback complete; diagnostic log retained at $LOG_FILE"
)
