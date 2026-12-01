#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
RUNTIME=${1:-"$ROOT/build/runtime"}
CONFIG=${2:-"$ROOT/build/config"}
CACHE=${3:-"$ROOT/build/cache"}
TEST_HOME=$(mktemp -d)
cleanup() {
  status=$?
  if ((status != 0)); then
    [[ ! -f "$TEST_HOME/pty.out" ]] || cat "$TEST_HOME/pty.out" >&2
    [[ ! -f "$TEST_HOME/pty.err" ]] || cat "$TEST_HOME/pty.err" >&2
  fi
  rm -rf -- "$TEST_HOME"
  return "$status"
}
trap cleanup EXIT

export HOME="$TEST_HOME"
export XDG_STATE_HOME="$TEST_HOME/state"
export XDG_CACHE_HOME="$TEST_HOME/cache"
export ZDOTDIR="$CONFIG/zsh"
export DEV_TERMINAL_RUNTIME="$RUNTIME"
export DEV_TERMINAL_CONFIG="$CONFIG"
export DEV_TERMINAL_CACHE="$CACHE"
export TERM=xterm-256color
export http_proxy=http://127.0.0.1:1 https_proxy=http://127.0.0.1:1
export HTTP_PROXY=$http_proxy HTTPS_PROXY=$https_proxy

mkdir "$TEST_HOME/repository"
git -C "$TEST_HOME/repository" init --quiet
cd "$TEST_HOME/repository"

probe='
  source "$ZDOTDIR/.zshrc" || return 1
  zmodload zsh/complete || return 1
  zmodload zsh/zutil || return 1
  [[ $HISTFILE == $XDG_STATE_HOME/dev-terminal/zsh/history ]] || return 1
  (( $+functions[fzf-history-widget] )) || return 2
  (( $+functions[fzf-file-widget] )) || return 3
  (( $+functions[fzf-cd-widget] )) || return 4
  (( $+functions[fzf-git-files-widget] )) || return 5
  (( $+functions[_zsh_autosuggest_start] )) || return 6
  (( $+functions[p10k] )) || return 7
  (( $+functions[z] )) || return 8
  (( $+functions[zi] )) || return 20
  zoxide add "$HOME/repository" || return 21
  [[ $(zoxide query repository) == "$HOME/repository" ]] || return 22
  cd "$HOME" || return 23
  z repository || return 24
  [[ $PWD == "$HOME/repository" ]] || return 25
  [[ ${ZSH_HIGHLIGHT_HIGHLIGHTERS[1]} == main ]] || return 9
  [[ $(bindkey "^R") == *fzf-history-widget* ]] || return 10
  [[ $(bindkey "^T") == *fzf-file-widget* ]] || return 11
  [[ $(bindkey "^[c") == *fzf-cd-widget* ]] || return 12
  [[ $(bindkey "^G") == *fzf-git-files-widget* ]] || return 13
  [[ $GITSTATUS_DAEMON == $DEV_TERMINAL_RUNTIME/bin/gitstatusd && -x $GITSTATUS_DAEMON ]] || return 14
  [[ ${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS[(r)vcs]} == vcs ]] || return 15
  source "$DEV_TERMINAL_CACHE/zsh/plugins/powerlevel10k/gitstatus/gitstatus.plugin.zsh" || return 16
  gitstatus_start -s -1 -u -1 -c -1 -d -1 DEV_TEST || return 17
  gitstatus_query -t 5 DEV_TEST || return 18
  [[ $VCS_STATUS_WORKDIR == $HOME/repository ]] || return 19
  gitstatus_stop DEV_TEST
  print -s -- dev-terminal-history-probe
  fc -W "$HISTFILE"
'
printf '%s\n' "$probe" > "$TEST_HOME/probe.zsh"
printf -v zsh_command '%q ' "$RUNTIME/bin/zsh" -dfi "$TEST_HOME/probe.zsh"
tracer=()
if [[ ${DEV_TERMINAL_NO_STRACE:-0} != 1 ]] && command -v strace >/dev/null 2>&1; then
  tracer=(strace -f -e trace=network -o "$TEST_HOME/network.trace")
fi
"${tracer[@]}" script -q -e -c "$zsh_command" /dev/null >"$TEST_HOME/pty.out" 2>"$TEST_HOME/pty.err"
if [[ -f "$TEST_HOME/network.trace" ]]; then
  python3 - "$TEST_HOME/network.trace" <<'PY'
from pathlib import Path
import sys
lines = [line for line in Path(sys.argv[1]).read_text().splitlines() if "AF_INET" in line]
if lines:
    raise SystemExit("unexpected IP network activity:\n" + "\n".join(lines))
PY
fi
[[ $(<"$TEST_HOME/pty.out") != *"failed to load module"* ]]
[[ ! -s "$TEST_HOME/pty.err" ]]
[[ $(tail -n 1 "$XDG_STATE_HOME/dev-terminal/zsh/history") == *dev-terminal-history-probe* ]]

printf 'zsh integration tests: plugins, prompt, fzf bindings, modules and history passed\n'
