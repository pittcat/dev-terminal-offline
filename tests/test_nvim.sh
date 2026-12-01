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
    [[ ! -f "$TEST_HOME/first.out" ]] || cat "$TEST_HOME/first.out" >&2
    [[ ! -f "$TEST_HOME/first.err" ]] || cat "$TEST_HOME/first.err" >&2
    [[ ! -f "$TEST_HOME/missing.out" ]] || cat "$TEST_HOME/missing.out" >&2
    [[ ! -f "$TEST_HOME/missing.err" ]] || cat "$TEST_HOME/missing.err" >&2
  fi
  rm -rf -- "$TEST_HOME"
  return "$status"
}
trap cleanup EXIT

export HOME="$TEST_HOME/home"
export XDG_STATE_HOME="$TEST_HOME/state"
export XDG_CACHE_HOME="$TEST_HOME/xdg-cache"
export XDG_CONFIG_HOME="$TEST_HOME/xdg-config"
export PATH="$RUNTIME/bin:/usr/bin:/bin"
export TERM=xterm-256color
export http_proxy=http://127.0.0.1:1 https_proxy=http://127.0.0.1:1
export HTTP_PROXY=$http_proxy HTTPS_PROXY=$https_proxy
export DEV_TEST_REPO="$TEST_HOME/repository"
mkdir -p "$HOME" "$DEV_TEST_REPO" "$TEST_HOME/relocated/config" "$TEST_HOME/relocated/cache"
cp -a "$CONFIG/nvim" "$TEST_HOME/relocated/config/nvim"
cp -a "$CACHE/nvim" "$TEST_HOME/relocated/cache/nvim"
NVIM_CONFIG="$TEST_HOME/relocated/config/nvim/init.lua"

git -C "$DEV_TEST_REPO" init --quiet
git -C "$DEV_TEST_REPO" config user.name 'Offline Test'
git -C "$DEV_TEST_REPO" config user.email 'offline@example.invalid'
printf 'int main(void) { return 0; }\n' > "$DEV_TEST_REPO/tracked.c"
git -C "$DEV_TEST_REPO" add tracked.c
git -C "$DEV_TEST_REPO" commit --quiet -m initial
printf 'int main(void) { return 1; }\n' > "$DEV_TEST_REPO/tracked.c"
printf 'telescope-search-sentinel\n' > "$DEV_TEST_REPO/search.txt"

cat > "$TEST_HOME/probe.lua" <<'LUA'
local expected = {
  'lazy.nvim', 'nvim-lspconfig', 'nvim-cmp', 'cmp-nvim-lsp', 'cmp-buffer', 'cmp-path',
  'nvim-treesitter', 'telescope.nvim', 'plenary.nvim', 'gitsigns.nvim', 'lualine.nvim',
  'nvim-autopairs', 'oil.nvim', 'vim-better-default', 'vim-surround', 'which-key.nvim',
}
local plugins = require('lazy.core.config').plugins
for _, name in ipairs(expected) do
  local item = assert(plugins[name], 'plugin not registered: ' .. name)
  assert(item.dir == vim.g.devterminal_plugin_root .. '/' .. name, 'non-local plugin path: ' .. name)
  assert(vim.uv.fs_stat(item.dir), 'plugin not loaded from local cache: ' .. name)
end
assert(vim.fn.exists ':Telescope' == 2, 'Telescope command missing')
assert(vim.fn.exists ':Oil' == 2, 'Oil command missing')
assert(package.loaded.cmp, 'nvim-cmp not initialized')
assert(package.loaded.gitsigns, 'gitsigns not initialized')
assert(package.loaded.lualine, 'lualine not initialized')
assert(package.loaded['nvim-autopairs'], 'nvim-autopairs not initialized')
assert(vim.g.loaded_vim_better_default == 1, 'vim-better-default not initialized')
assert(vim.g.loaded_surround == 1, 'vim-surround not initialized')
assert(package.loaded['which-key'], 'which-key not initialized')
assert(vim.fn.exists ':WhichKey' == 2, 'WhichKey command missing')
assert(vim.fn.maparg('H', 'n') == '^', 'vim-better-default H mapping missing')
assert(vim.fn.maparg('<leader>q', 'n'):find('diagnostic', 1, true), 'project diagnostic mapping was not restored')
assert(vim.o.showmode == false and vim.o.scrolloff == 10, 'project display defaults were not restored')
assert(require('which-key.config').options.icons.mappings == false, 'which-key icon override missing')
assert(vim.fn.executable 'rg' == 1 and vim.fn.executable 'fd' == 1, 'search runtime missing')

vim.api.nvim_buf_set_lines(0, 0, -1, false, { '"Hello world!"' })
vim.api.nvim_win_set_cursor(0, { 1, 3 })
vim.cmd([[normal cs"']])
assert(vim.api.nvim_buf_get_lines(0, 0, -1, false)[1] == [['Hello world!']], 'vim-surround change probe failed')

local samples = {
  c = 'int main(void) { return 0; }',
  cpp = 'int main() { auto x = 1; return x; }',
  rust = 'fn main() { let x = 1; }',
  python = 'def f():\n    return 1\n',
  bash = 'foo() { echo hi; }\n',
  lua = 'local x = 1\nprint(x)\n',
  json = '{"x": [1, true]}',
  yaml = 'root:\n  - item\n',
  markdown = '# Title\n\nHello **world**.\n',
  markdown_inline = 'Hello **world**',
}
for language, source in pairs(samples) do
  local ok, err = pcall(vim.treesitter.language.add, language)
  assert(ok, language .. ': ' .. tostring(err))
  local parser = vim.treesitter.get_string_parser(source, language)
  local trees = parser:parse()
  assert(trees and trees[1] and trees[1]:root(), 'parse failed: ' .. language)
  assert(vim.treesitter.query.get(language, 'highlights'), 'highlight query missing: ' .. language)
end

vim.cmd('edit ' .. vim.fn.fnameescape(vim.env.DEV_TEST_REPO .. '/tracked.c'))
assert(vim.wait(3000, function() return vim.b.gitsigns_status_dict ~= nil end, 50), 'gitsigns did not attach')
assert(vim.b.gitsigns_status_dict.root == vim.env.DEV_TEST_REPO, 'gitsigns repository mismatch')
local found = vim.fn.system { 'rg', '--fixed-strings', 'telescope-search-sentinel', vim.env.DEV_TEST_REPO .. '/search.txt' }
assert(vim.v.shell_error == 0 and found:find('telescope-search-sentinel', 1, true), 'search probe failed')

require('telescope.builtin').find_files { cwd = vim.env.DEV_TEST_REPO }
local prompt = vim.api.nvim_get_current_buf()
local picker
assert(vim.wait(3000, function()
  picker = require('telescope.actions.state').get_current_picker(prompt)
  return picker and picker.manager and picker.manager:num_results() >= 2
end, 50), 'Telescope did not return file results')
local telescope_found = false
for entry in picker.manager:iter() do
  if tostring(entry.value):find('search.txt', 1, true) then telescope_found = true end
end
require('telescope.actions').close(prompt)
assert(telescope_found, 'Telescope did not find search.txt')

print('DEVTERMINAL_NVIM_OK')
vim.cmd 'qa!'
LUA

run_nvim() {
  local output=$1
  shift
  timeout 40 "$RUNTIME/bin/nvim" --headless -u "$NVIM_CONFIG" "$@" >"$TEST_HOME/$output.out" 2>"$TEST_HOME/$output.err"
  local report
  report=$(cat "$TEST_HOME/$output.out" "$TEST_HOME/$output.err")
  [[ "$report" == *DEVTERMINAL_NVIM_OK* ]]
  [[ "$report" != *"E5113"* ]]
}

tracer=()
if [[ ${DEV_TERMINAL_NO_STRACE:-0} != 1 ]] && command -v strace >/dev/null 2>&1; then
  tracer=(strace -f -e trace=network -o "$TEST_HOME/network.trace")
fi
timeout 40 "${tracer[@]}" \
  "$RUNTIME/bin/nvim" --headless -u "$NVIM_CONFIG" -c "luafile $TEST_HOME/probe.lua" \
  >"$TEST_HOME/first.out" 2>"$TEST_HOME/first.err"
first_report=$(cat "$TEST_HOME/first.out" "$TEST_HOME/first.err")
[[ "$first_report" == *DEVTERMINAL_NVIM_OK* ]]
[[ "$first_report" != *"Error detected"* && "$first_report" != *"E5113"* ]]
if [[ -f "$TEST_HOME/network.trace" ]]; then
  python3 - "$TEST_HOME/network.trace" <<'PY'
from pathlib import Path
import sys
lines = [line for line in Path(sys.argv[1]).read_text().splitlines() if "AF_INET" in line]
if lines:
    raise SystemExit("unexpected IP network activity:\n" + "\n".join(lines))
PY
fi

run_nvim second -c "luafile $TEST_HOME/probe.lua"
second_report=$(cat "$TEST_HOME/second.out" "$TEST_HOME/second.err")
[[ "$second_report" != *"Error detected"* ]]

mv "$TEST_HOME/relocated/cache/nvim/lazy/cmp-path" "$TEST_HOME/cmp-path.missing"
cat > "$TEST_HOME/missing.lua" <<'LUA'
vim.cmd 'checkhealth devterminal'
local report = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n')
assert(report:find('Missing local plugin: .*cmp%-path'), 'missing plugin was not diagnosed')
assert(not vim.uv.fs_stat(vim.g.devterminal_plugin_root .. '/cmp-path'), 'missing plugin was downloaded')
print('DEVTERMINAL_NVIM_OK')
vim.cmd 'qa!'
LUA
run_nvim missing -c "luafile $TEST_HOME/missing.lua"
[[ ! -e "$TEST_HOME/relocated/cache/nvim/lazy/cmp-path" ]]

printf 'neovim integration tests: 16 plugins, 10 parsers, search, git, relocation, restart and no-network startup passed\n'
