: "${DEV_TERMINAL_RUNTIME:?DEV_TERMINAL_RUNTIME is required}"
: "${DEV_TERMINAL_CACHE:?DEV_TERMINAL_CACHE is required}"
: "${DEV_TERMINAL_CONFIG:?DEV_TERMINAL_CONFIG is required}"

export DEV_TERMINAL_RUNTIME DEV_TERMINAL_CACHE DEV_TERMINAL_CONFIG
export DEV_TERMINAL_STATE_HOME=${XDG_STATE_HOME:-$HOME/.local/state}/dev-terminal
export DEV_TERMINAL_CACHE_HOME=${XDG_CACHE_HOME:-$HOME/.cache}/dev-terminal
export HISTFILE=$DEV_TERMINAL_STATE_HOME/zsh/history
export HISTSIZE=50000 SAVEHIST=50000
export GITSTATUS_DAEMON=$DEV_TERMINAL_RUNTIME/bin/gitstatusd
export GITSTATUS_CACHE_DIR=$DEV_TERMINAL_CACHE_HOME/gitstatus
export LESS='-FRX'
export MANWIDTH=100

mkdir -p -- "$DEV_TERMINAL_STATE_HOME/zsh" "$DEV_TERMINAL_CACHE_HOME/zsh" "$GITSTATUS_CACHE_DIR"

typeset -a dev_terminal_fpath
for dev_terminal_dir in "${fpath[@]}"; do
  case "$dev_terminal_dir" in
    /usr/share/zsh/*) dev_terminal_fpath+=("$DEV_TERMINAL_RUNTIME/share/zsh/${dev_terminal_dir#/usr/share/zsh/}") ;;
    *) dev_terminal_fpath+=("$dev_terminal_dir") ;;
  esac
done
fpath=("$DEV_TERMINAL_CACHE/zsh/plugins/zsh-completions/src" "${dev_terminal_fpath[@]}")
module_path=("$DEV_TERMINAL_RUNTIME/lib/zsh/$ZSH_VERSION" "${module_path[@]}")
path=("$DEV_TERMINAL_RUNTIME/bin" "${path[@]}")
typeset -U path fpath module_path
export PATH

unset dev_terminal_dir dev_terminal_fpath
