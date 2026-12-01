local M = {}

function M.check()
  vim.health.start 'dev-terminal offline'
  if vim.fn.has 'nvim-0.11' == 1 then
    vim.health.ok('Neovim 0.11 or newer')
  else
    vim.health.error('Neovim 0.11 or newer is required')
  end

  local plugins = { 'lazy.nvim', 'nvim-lspconfig', 'nvim-cmp', 'cmp-nvim-lsp', 'cmp-buffer', 'cmp-path',
    'nvim-treesitter', 'telescope.nvim', 'plenary.nvim', 'gitsigns.nvim', 'lualine.nvim', 'nvim-autopairs', 'oil.nvim',
    'vim-better-default', 'vim-surround', 'which-key.nvim' }
  for _, name in ipairs(plugins) do
    local path = vim.g.devterminal_plugin_root .. '/' .. name
    if vim.uv.fs_stat(path) then
      vim.health.ok('Local plugin: ' .. name)
    else
      vim.health.error('Missing local plugin: ' .. path)
    end
  end

  for _, language in ipairs { 'c', 'cpp', 'rust', 'python', 'bash', 'lua', 'json', 'yaml', 'markdown', 'markdown_inline' } do
    if pcall(vim.treesitter.language.add, language) then
      vim.health.ok('Treesitter parser: ' .. language)
    else
      vim.health.error('Missing Treesitter parser: ' .. language)
    end
  end
end

return M
