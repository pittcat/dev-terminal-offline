deploy_config() {
  [[ ! -e $CONFIG_ROOT && ! -L $CONFIG_ROOT ]] || die "config destination was not backed up: $CONFIG_ROOT"
  cp -a "$VERSION_DIR/config" "$CONFIG_ROOT"
}
