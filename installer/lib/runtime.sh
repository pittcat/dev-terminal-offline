copy_payload() {
  local destination=$1 path
  mkdir -p "$destination"
  for path in runtime config cache installer install.sh uninstall.sh upgrade.sh check.sh versions.env README.md; do
    cp -a "$PACKAGE_ROOT/$path" "$destination/"
  done
  for path in manifest.json SHA256SUMS licenses docs; do
    if [[ -e "$PACKAGE_ROOT/$path" ]]; then cp -a "$PACKAGE_ROOT/$path" "$destination/"; fi
  done
  printf '%s\n' "$PROJECT_VERSION" > "$destination/.dev-terminal-version"
}

generate_launchers() {
  local root=$1
  mkdir -p "$root/bin"
  cat > "$root/bin/devterminal-env" <<'EOF'
#!/usr/bin/env bash
DEV_TERMINAL_ROOT=$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)
export DEV_TERMINAL_RUNTIME="$DEV_TERMINAL_ROOT/runtime"
export DEV_TERMINAL_CONFIG="${DEV_TERMINAL_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/dev-terminal}"
export DEV_TERMINAL_CACHE="$DEV_TERMINAL_ROOT/cache"
export DEV_TERMINAL_NVIM_CACHE="$DEV_TERMINAL_CACHE/nvim"
export PATH="$DEV_TERMINAL_RUNTIME/bin:$PATH"
EOF
  cat > "$root/bin/devzsh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/devterminal-env"
export ZDOTDIR="$DEV_TERMINAL_CONFIG/zsh"
exec "$DEV_TERMINAL_RUNTIME/bin/zsh" "$@"
EOF
  cat > "$root/bin/devnvim" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/devterminal-env"
exec "$DEV_TERMINAL_RUNTIME/bin/nvim" -u "$DEV_TERMINAL_CONFIG/nvim/init.lua" "$@"
EOF
  cat > "$root/bin/devfzf" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/devterminal-env"
exec "$DEV_TERMINAL_RUNTIME/bin/fzf" "$@"
EOF
  cat > "$root/bin/dev-terminal-check" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/devterminal-env"
exec "$DEV_TERMINAL_ROOT/check.sh"
EOF
  chmod +x "$root/bin/devzsh" "$root/bin/devnvim" "$root/bin/devfzf" "$root/bin/dev-terminal-check"
}

switch_current() {
  local temporary="$OPT_ROOT/.current.install.$$"
  ln -s "$PROJECT_VERSION" "$temporary"
  mv -Tf "$temporary" "$CURRENT_LINK"
}

create_launcher_links() {
  local name
  for name in "${LAUNCHERS[@]}"; do
    ln -s "$CURRENT_LINK/bin/$name" "$BIN_DIR/$name"
  done
}

verify_installed_root() {
  local root=$1 config=$2
  verify_library_dependencies "$root"
  "$root/check.sh" --root "$root" --config "$config" --skip-launchers
}
