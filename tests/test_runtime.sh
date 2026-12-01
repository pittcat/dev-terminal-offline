#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
RUNTIME=${1:-"$ROOT/build/runtime"}

for name in zsh nvim fzf rg fd bat zoxide; do
  [[ -x "$RUNTIME/bin/$name" ]] || { printf 'missing executable: %s\n' "$name" >&2; exit 1; }
done

[[ -f "$RUNTIME/share/nvim/runtime/lua/vim/lsp.lua" ]]
[[ -f "$RUNTIME/share/zsh/functions/Completion/compinit" ]]
[[ -f "$RUNTIME/lib/zsh/5.8.1/zsh/complete.so" ]]

HOME=$(mktemp -d)
trap 'rm -rf -- "$HOME"' EXIT
export HOME
export PATH=/usr/bin:/bin
export NO_PROXY='*'

"$RUNTIME/bin/zsh" -f -c '[[ $ZSH_VERSION == 5.8.1 ]]'
"$RUNTIME/bin/nvim" --headless -u NONE '+lua assert(vim.fn.has("nvim-0.11") == 1)' '+qa!'
[[ $("$RUNTIME/bin/fzf" --version) == 0.65.2* ]]
[[ $("$RUNTIME/bin/rg" --version | head -n 1) == ripgrep\ 14.1.1* ]]
[[ $("$RUNTIME/bin/fd" --version) == fd\ 10.2.0 ]]
[[ $("$RUNTIME/bin/bat" --version) == bat\ 0.25.0* ]]
[[ $("$RUNTIME/bin/zoxide" --version) == zoxide\ 0.9.8 ]]

printf 'runtime smoke tests: 7/7 components passed\n'
