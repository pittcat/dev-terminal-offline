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
  plugin 'vim-surround',
  plugin('which-key.nvim', {
    opts = {
      icons = {
        mappings = false,
        rules = false,
        keys = {
          Up = 'Up ', Down = 'Down ', Left = 'Left ', Right = 'Right ',
          C = 'Ctrl+', M = 'Alt+', D = 'Super+', S = 'Shift+',
          CR = 'Enter ', Esc = 'Esc ', ScrollWheelDown = 'WheelDown ', ScrollWheelUp = 'WheelUp ',
          NL = 'Enter ', BS = 'Backspace ', Space = 'Space ', Tab = 'Tab ',
          F1 = 'F1 ', F2 = 'F2 ', F3 = 'F3 ', F4 = 'F4 ', F5 = 'F5 ', F6 = 'F6 ',
          F7 = 'F7 ', F8 = 'F8 ', F9 = 'F9 ', F10 = 'F10 ', F11 = 'F11 ', F12 = 'F12 ',
        },
      },
    },
    config = function(_, opts)
      require('which-key').setup(opts)
      vim.keymap.set('n', '<leader>?', function() require('which-key').show { global = false } end, { desc = 'Buffer local keymaps' })
    end,
  }),
  plugin('vim-better-default', {
    config = function()
      vim.o.showmode = false
      vim.o.scrolloff = 10
      vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
      local undo_dir = vim.fn.stdpath('state') .. '/undo'
      vim.fn.mkdir(undo_dir, 'p')
      vim.o.undodir = undo_dir .. '//'
      vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic quickfix list' })
    end,
  }),
}
