local plugin = require 'devterminal.plugin'

return {
  plugin 'plenary.nvim',
  plugin('telescope.nvim', {
    dependencies = { 'plenary.nvim' },
    opts = {
      defaults = { path_display = { 'truncate' } },
    },
    config = function(_, opts)
      require('telescope').setup(opts)
      local builtin = require 'telescope.builtin'
      vim.keymap.set('n', '<leader>ff', builtin.find_files, { desc = 'Find files' })
      vim.keymap.set('n', '<leader>fg', builtin.live_grep, { desc = 'Live grep' })
      vim.keymap.set('n', '<leader>fb', builtin.buffers, { desc = 'Find buffers' })
      vim.keymap.set('n', '<leader>fh', builtin.help_tags, { desc = 'Find help' })
      vim.keymap.set('n', '<leader>fd', builtin.diagnostics, { desc = 'Find diagnostics' })
    end,
  }),
  plugin('oil.nvim', {
    opts = { default_file_explorer = true },
    config = function(_, opts)
      require('oil').setup(opts)
      vim.keymap.set('n', '-', '<cmd>Oil<CR>', { desc = 'Open parent directory' })
      vim.keymap.set('n', '<leader>e', '<cmd>Oil<CR>', { desc = 'Open file explorer' })
    end,
  }),
  plugin('gitsigns.nvim', {
    opts = {
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
    },
  }),
  plugin('lualine.nvim', {
    opts = {
      options = {
        icons_enabled = false,
        section_separators = '',
        component_separators = '|',
      },
    },
  }),
  plugin('nvim-autopairs', {
    opts = { check_ts = true },
  }),
}
