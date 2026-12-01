#!/usr/bin/env bash
set -euo pipefail
PACKAGE_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$PACKAGE_ROOT/versions.env"
for library in common detect; do
  # shellcheck source=/dev/null
  source "$PACKAGE_ROOT/installer/lib/$library.sh"
done

ROOT=$PACKAGE_ROOT
CONFIG=
SKIP_LAUNCHERS=0
while (($#)); do
  case $1 in
    --root) ROOT=$2; shift 2 ;;
    --config) CONFIG=$2; shift 2 ;;
    --skip-launchers) SKIP_LAUNCHERS=1; shift ;;
    *) die "usage: $0 [--root DIR] [--config DIR] [--skip-launchers]" ;;
  esac
done
setup_paths
CONFIG=${CONFIG:-$CONFIG_ROOT}
detect_system
check_payload
verify_library_dependencies "$ROOT"

for name in zsh nvim fzf rg fd bat zoxide gitstatusd; do
  [[ -x $ROOT/runtime/bin/$name ]] || die "missing runtime executable: $name"
done
for path in zsh/.zshrc zsh/environment.zsh nvim/init.lua nvim/lazy-lock.json fzf/fzf.zsh; do
  [[ -f $CONFIG/$path ]] || die "missing configuration: $CONFIG/$path"
done
for name in lazy.nvim nvim-lspconfig nvim-cmp cmp-nvim-lsp cmp-buffer cmp-path nvim-treesitter telescope.nvim plenary.nvim gitsigns.nvim lualine.nvim nvim-autopairs oil.nvim vim-better-default vim-surround which-key.nvim; do
  [[ -d $ROOT/cache/nvim/lazy/$name ]] || die "missing Neovim plugin: $name"
done
for name in zsh-autosuggestions zsh-syntax-highlighting zsh-completions powerlevel10k; do
  [[ -d $ROOT/cache/zsh/plugins/$name ]] || die "missing Zsh plugin: $name"
done
for language in c cpp rust python bash lua json yaml markdown markdown_inline; do
  [[ -f $ROOT/cache/nvim/parser/$language.so ]] || die "missing Treesitter parser: $language"
done

export DEV_TERMINAL_RUNTIME="$ROOT/runtime"
export DEV_TERMINAL_CONFIG="$CONFIG"
export DEV_TERMINAL_CACHE="$ROOT/cache"
export DEV_TERMINAL_NVIM_CACHE="$ROOT/cache/nvim"
export ZDOTDIR="$CONFIG/zsh"
export PATH="$ROOT/runtime/bin:$PATH"
"$ROOT/runtime/bin/zsh" -f -c '[[ $ZSH_VERSION == 5.8.1 ]]'
"$ROOT/runtime/bin/nvim" --headless -u "$CONFIG/nvim/init.lua" \
  '+lua assert(vim.treesitter.language.add("c")); assert(vim.fn.exists(":Telescope") == 2)' '+qa!'
[[ $("$ROOT/runtime/bin/fzf" --version) == 0.65.2* ]] || die 'fzf version mismatch'

if ((!SKIP_LAUNCHERS)); then
  for name in "${LAUNCHERS[@]}"; do
    is_our_launcher "$name" || die "launcher is missing or not owned by DevTerminal: $BIN_DIR/$name"
  done
fi
info 'installation check passed: platform, runtime, config, plugins, parsers and launchers'
