local plugin = require 'devterminal.plugin'

return {
  plugin('nvim-lspconfig', {
    config = function()
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('devterminal-lsp-attach', { clear = true }),
        callback = function(event)
          local function map(keys, fn, desc)
            vim.keymap.set('n', keys, fn, { buffer = event.buf, desc = desc })
          end
          map('gd', vim.lsp.buf.definition, 'Go to definition')
          map('gr', vim.lsp.buf.references, 'Find references')
          map('gI', vim.lsp.buf.implementation, 'Go to implementation')
          map('K', vim.lsp.buf.hover, 'Hover documentation')
          map('<leader>rn', vim.lsp.buf.rename, 'Rename symbol')
          map('<leader>ca', vim.lsp.buf.code_action, 'Code action')
        end,
      })

      local capabilities = require('cmp_nvim_lsp').default_capabilities()
      local servers = {
        { 'clangd', 'clangd' },
        { 'rust_analyzer', 'rust-analyzer' },
        { 'lua_ls', 'lua-language-server' },
        { 'bashls', 'bash-language-server' },
        { 'cmake', 'cmake-language-server' },
      }
      if vim.fn.executable 'basedpyright' == 1 then
        table.insert(servers, { 'basedpyright', 'basedpyright' })
      elseif vim.fn.executable 'pyright' == 1 then
        table.insert(servers, { 'pyright', 'pyright' })
      end

      for _, item in ipairs(servers) do
        local server, executable = item[1], item[2]
        if vim.fn.executable(executable) == 1 then
          vim.lsp.config(server, { capabilities = capabilities })
          vim.lsp.enable(server)
        end
      end
    end,
  }),
}
