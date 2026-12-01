source "$ZDOTDIR/environment.zsh"

setopt EXTENDED_HISTORY INC_APPEND_HISTORY_TIME HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS HIST_VERIFY
setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS INTERACTIVE_COMMENTS
setopt COMPLETE_IN_WORD ALWAYS_TO_END AUTO_MENU NO_BEEP

zmodload zsh/complist
autoload -Uz compinit
compinit -i -d "$DEV_TERMINAL_CACHE_HOME/zsh/zcompdump"

source "$ZDOTDIR/aliases.zsh"
source "$DEV_TERMINAL_CONFIG/fzf/fzf.zsh"

if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh --cmd z)"
fi

if [[ -r "$DEV_TERMINAL_CACHE/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" ]]; then
  source "$DEV_TERMINAL_CACHE/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
else
  print -u2 'dev-terminal: zsh-autosuggestions is missing'
fi

source "$ZDOTDIR/.p10k.zsh"
if [[ -r "$DEV_TERMINAL_CACHE/zsh/plugins/powerlevel10k/powerlevel10k.zsh-theme" ]]; then
  source "$DEV_TERMINAL_CACHE/zsh/plugins/powerlevel10k/powerlevel10k.zsh-theme"
else
  print -u2 'dev-terminal: powerlevel10k is missing; using fallback prompt'
  PROMPT='%F{blue}%~%f %# '
fi

if [[ -r "$DEV_TERMINAL_CACHE/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
  source "$DEV_TERMINAL_CACHE/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
else
  print -u2 'dev-terminal: zsh-syntax-highlighting is missing'
fi
