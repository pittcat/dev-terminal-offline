local specs = {
  require('devterminal.plugin') 'lazy.nvim',
}

for _, module in ipairs { 'editor', 'completion', 'treesitter', 'lsp' } do
  vim.list_extend(specs, require('devterminal.plugins.' .. module))
end

return specs
