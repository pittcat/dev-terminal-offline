if command -v fd >/dev/null 2>&1; then
  export FZF_DEFAULT_COMMAND='fd --hidden --follow --exclude .git --type f'
  export FZF_ALT_C_COMMAND='fd --hidden --follow --exclude .git --type d'
else
  export FZF_DEFAULT_COMMAND='find . -path ./.git -prune -o -type f -print'
  export FZF_ALT_C_COMMAND='find . -path ./.git -prune -o -type d -print'
fi
export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
export FZF_DEFAULT_OPTS='--height=60% --layout=reverse --border --preview-window=right,60%,wrap --preview="if [ -d {} ]; then ls -la {}; else bat --color=always --style=numbers --line-range=:200 {} 2>/dev/null || sed -n 1,200p {}; fi"'
export FZF_CTRL_R_OPTS='--scheme=history --preview-window=hidden'
export FZF_ALT_C_OPTS='--preview="ls -la {}"'

source "$DEV_TERMINAL_CONFIG/fzf/key-bindings.zsh"
source "$DEV_TERMINAL_CONFIG/fzf/completion.zsh"

function fzf-git-files-widget() {
  local root selected
  root=$(command git rev-parse --show-toplevel 2>/dev/null) || {
    zle -M 'dev-terminal: not inside a Git worktree'
    return 0
  }
  selected=$(command git -C "$root" ls-files | command fzf --prompt='git files> ') || return 0
  LBUFFER+="${(q)selected}"
  zle reset-prompt
}
zle -N fzf-git-files-widget
bindkey '^G' fzf-git-files-widget
