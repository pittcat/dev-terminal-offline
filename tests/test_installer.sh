#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TEST_HOME=$(mktemp -d)
cleanup() {
  status=$?
  if ((status != 0)); then
    for output in install check devzsh upgrade failed-upgrade uninstall conflict rollback-install; do
      [[ ! -f "$TEST_HOME/$output.out" ]] || { printf '\n--- %s ---\n' "$output" >&2; cat "$TEST_HOME/$output.out" >&2; }
    done
  fi
  rm -rf -- "$TEST_HOME"
  return "$status"
}
trap cleanup EXIT

stage_package() {
  local destination=$1 version=$2 path
  mkdir -p "$destination"
  for path in runtime config cache; do cp -a "$ROOT/build/$path" "$destination/"; done
  for path in installer install.sh uninstall.sh upgrade.sh check.sh README.md; do cp -a "$ROOT/$path" "$destination/"; done
  printf 'DEV_TERMINAL_VERSION=%s\nDEV_TERMINAL_PLATFORM=linux-x86_64\nDEV_TERMINAL_MIN_GLIBC=2.35\nDEV_TERMINAL_SUPPORTED_UBUNTU="22.04 24.04"\n' "${version#v}" > "$destination/versions.env"
}

stage_package "$TEST_HOME/package-v1.0.0" v1.0.0
export HOME="$TEST_HOME/home"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
export PATH=/usr/bin:/bin
export TERM=xterm-256color
export http_proxy=http://127.0.0.1:1 https_proxy=http://127.0.0.1:1
export HTTP_PROXY=$http_proxy HTTPS_PROXY=$https_proxy
mkdir -p "$XDG_CONFIG_HOME/nvim" "$HOME/.local/bin"
printf '# user zsh sentinel\n' > "$HOME/.zshrc"
printf '# user bash sentinel\n' > "$HOME/.bashrc"
printf '%s\n' '-- user nvim sentinel' > "$XDG_CONFIG_HOME/nvim/init.lua"
user_hashes_before=$(sha256sum "$HOME/.zshrc" "$HOME/.bashrc" "$XDG_CONFIG_HOME/nvim/init.lua")

strace -f -e trace=network -o "$TEST_HOME/install-network.trace" \
  "$TEST_HOME/package-v1.0.0/install.sh" >"$TEST_HOME/install.out" 2>&1
python3 - "$TEST_HOME/install-network.trace" <<'PY'
from pathlib import Path
import sys
lines = [line for line in Path(sys.argv[1]).read_text().splitlines() if "AF_INET" in line]
if lines:
    raise SystemExit("unexpected installer IP network activity:\n" + "\n".join(lines))
PY

OPT="$HOME/.local/opt/dev-terminal"
BIN="$HOME/.local/bin"
CONFIG="$XDG_CONFIG_HOME/dev-terminal"
STATE="$XDG_STATE_HOME/dev-terminal"
[[ $(readlink "$OPT/current") == v1.0.0 ]]
[[ -f $OPT/v1.0.0/.dev-terminal-version && -f $OPT/v1.0.0/README.md && -d $OPT/v1.0.0/cache/nvim/lazy ]]
[[ -f $CONFIG/nvim/init.lua && -f $CONFIG/zsh/.zshrc && -f $STATE/install-manifest.json ]]
python3 - "$STATE/install-manifest.json" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
assert m['project'] == 'dev-terminal-offline'
assert m['version'] == 'v1.0.0'
assert len(m['launchers']) == 4
PY
"$BIN/dev-terminal-check" >"$TEST_HOME/check.out" 2>&1
[[ $("$BIN/devfzf" --version) == 0.65.2* ]]
"$BIN/devnvim" --headless '+lua assert(vim.fn.exists(":Oil") == 2); assert(vim.treesitter.language.add("rust"))' '+qa!'
zsh_probe='[[ $DEV_TERMINAL_RUNTIME -ef $HOME/.local/opt/dev-terminal/current/runtime ]] || return 1; (( $+functions[fzf-history-widget] )) || return 2; print -s -- installer-history-sentinel; fc -W "$HISTFILE"'
printf -v zsh_command '%q ' "$BIN/devzsh" -di -c "$zsh_probe"
script -q -e -c "$zsh_command" /dev/null >"$TEST_HOME/devzsh.out" 2>&1
[[ $(tail -n 1 "$STATE/zsh/history") == *installer-history-sentinel* ]]
[[ $user_hashes_before == "$(sha256sum "$HOME/.zshrc" "$HOME/.bashrc" "$XDG_CONFIG_HOME/nvim/init.lua")" ]]

backups_before=$(find "$STATE/backups" -mindepth 1 -maxdepth 1 -type d | wc -l)
"$TEST_HOME/package-v1.0.0/install.sh" >"$TEST_HOME/reinstall.out" 2>&1
backups_after=$(find "$STATE/backups" -mindepth 1 -maxdepth 1 -type d | wc -l)
[[ $backups_before == "$backups_after" ]]

stage_package "$TEST_HOME/package-v1.1.0" v1.1.0
"$TEST_HOME/package-v1.1.0/upgrade.sh" >"$TEST_HOME/upgrade.out" 2>&1
[[ $(readlink "$OPT/current") == v1.1.0 ]]
[[ -d $OPT/v1.0.0 && -d $OPT/v1.1.0 ]]
[[ -n $(find "$STATE/backups" -type d -name config -print -quit) ]]
"$BIN/dev-terminal-check" >"$TEST_HOME/upgrade-check.out" 2>&1
config_before_failed_upgrade=$(sha256sum "$CONFIG/nvim/init.lua")

stage_package "$TEST_HOME/package-v1.2.0" v1.2.0
rm "$TEST_HOME/package-v1.2.0/runtime/bin/nvim"
if "$TEST_HOME/package-v1.2.0/upgrade.sh" >"$TEST_HOME/failed-upgrade.out" 2>&1; then
  printf 'damaged upgrade unexpectedly succeeded\n' >&2
  exit 1
fi
[[ $(readlink "$OPT/current") == v1.1.0 ]]
[[ ! -e $OPT/v1.2.0 ]]
[[ $config_before_failed_upgrade == "$(sha256sum "$CONFIG/nvim/init.lua")" ]]
"$BIN/dev-terminal-check" >"$TEST_HOME/rollback-check.out" 2>&1
[[ -n $(find "$STATE/logs" -type f -name 'upgrade-*.log' -print -quit) ]]

"$TEST_HOME/package-v1.1.0/uninstall.sh" >"$TEST_HOME/uninstall.out" 2>&1
[[ ! -e $OPT/current && ! -e $OPT/v1.0.0 && ! -e $OPT/v1.1.0 ]]
for name in devzsh devnvim devfzf dev-terminal-check; do [[ ! -e $BIN/$name && ! -L $BIN/$name ]]; done
[[ ! -e $CONFIG && -f $STATE/zsh/history ]]
[[ -n $(find "$STATE/backups" -type d -name config -print -quit) ]]
[[ $user_hashes_before == "$(sha256sum "$HOME/.zshrc" "$HOME/.bashrc" "$XDG_CONFIG_HOME/nvim/init.lua")" ]]

export HOME="$TEST_HOME/conflict-home"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
mkdir -p "$HOME/.local/bin"
printf 'unrelated launcher sentinel\n' > "$HOME/.local/bin/devzsh"
if "$TEST_HOME/package-v1.0.0/install.sh" >"$TEST_HOME/conflict.out" 2>&1; then
  printf 'conflicting launcher was overwritten\n' >&2
  exit 1
fi
[[ $(<"$HOME/.local/bin/devzsh") == 'unrelated launcher sentinel' ]]
[[ ! -e $HOME/.local/opt/dev-terminal/current ]]
[[ -n $(find "$XDG_STATE_HOME/dev-terminal/logs" -type f -name 'install-*.log' -print -quit) ]]

export HOME="$TEST_HOME/rollback-home"
export XDG_CONFIG_HOME="$TEST_HOME/readonly-config"
export XDG_STATE_HOME="$HOME/.local/state"
mkdir -p "$XDG_CONFIG_HOME"
chmod 555 "$XDG_CONFIG_HOME"
if "$TEST_HOME/package-v1.0.0/install.sh" >"$TEST_HOME/rollback-install.out" 2>&1; then
  printf 'installation with an unwritable config destination unexpectedly succeeded\n' >&2
  exit 1
fi
chmod 755 "$XDG_CONFIG_HOME"
[[ ! -e $HOME/.local/opt/dev-terminal/current && ! -e $HOME/.local/opt/dev-terminal/v1.0.0 ]]
[[ ! -e $HOME/.local/bin/devzsh && ! -e $XDG_CONFIG_HOME/dev-terminal ]]
[[ -n $(find "$XDG_STATE_HOME/dev-terminal/logs" -type f -name 'install-*.log' -print -quit) ]]

printf 'installer tests: install, idempotency, launchers, upgrade, rollback, uninstall, conflicts and no-network passed\n'
