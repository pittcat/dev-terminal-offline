local source = debug.getinfo(1, 'S').source:sub(2)
local config_root = vim.fs.dirname(vim.fs.abspath(source))
local project_root = vim.fs.dirname(vim.fs.dirname(config_root))
local cache = vim.env.DEV_TERMINAL_NVIM_CACHE or (project_root .. '/cache/nvim')

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = false
vim.g.devterminal_nvim_cache = cache
vim.g.devterminal_plugin_root = cache .. '/lazy'

vim.opt.runtimepath:prepend(config_root)
require 'devterminal.core'

vim.opt.runtimepath:prepend(cache)
vim.opt.runtimepath:prepend(vim.g.devterminal_plugin_root .. '/lazy.nvim')

require('lazy').setup(require 'devterminal.plugins', {
  root = vim.g.devterminal_plugin_root,
  lockfile = config_root .. '/lazy-lock.json',
  defaults = { lazy = false },
  install = { missing = false },
  checker = { enabled = false },
  change_detection = { enabled = false, notify = false },
  rocks = { enabled = false },
  performance = { rtp = { reset = false } },
  ui = { border = 'rounded' },
})
