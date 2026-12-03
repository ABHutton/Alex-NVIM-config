return {
  {
    'christoomey/vim-tmux-navigator',
    lazy = false,
    init = function()
      -- Disable default maps; herdr nav owns <C-h/j/k/l> and falls back to
      -- TmuxNavigate* when $TMUX is set and you're not in a herdr pane.
      vim.g.tmux_navigator_no_mappings = 1
    end,
    config = function()
      -- Inside tuios, tuios_nvim_navigator.lua owns <C-h/j/k/l>.
      if vim.env.TUIOS_ENV == '1' then
        return
      end

      -- Inside Rex (and not inside tmux): move between nvim splits, and at the
      -- edge hand off to Rex with `rex focus <dir>`. Pairs with the ctrl+h/j/k/l
      -- bindings in ~/.config/rex/init.lua, which pass these keys through to nvim.
      if vim.env.REX_BLOCK and not vim.env.TMUX then
        local function nav(wincmd, dir)
          return function()
            local win = vim.api.nvim_get_current_win()
            vim.cmd('wincmd ' .. wincmd)
            if vim.api.nvim_get_current_win() == win then
              vim.system { 'rex', 'focus', dir }
            end
          end
        end
        local map = vim.keymap.set
        map('n', '<C-h>', nav('h', 'left'), { silent = true, desc = 'Focus left (nvim split or Rex pane)' })
        map('n', '<C-j>', nav('j', 'down'), { silent = true, desc = 'Focus down (nvim split or Rex pane)' })
        map('n', '<C-k>', nav('k', 'up'), { silent = true, desc = 'Focus up (nvim split or Rex pane)' })
        map('n', '<C-l>', nav('l', 'right'), { silent = true, desc = 'Focus right (nvim split or Rex pane)' })
        return
      end

      local matches = vim.fn.glob(
        vim.fn.expand '~/.config/herdr/plugins/github/vim-herdr-navigation-*/editor/nvim.lua',
        false,
        true
      )
      if matches[1] then
        dofile(matches[1])
        return
      end

      -- Fallback if the herdr plugin isn't installed: plain tmux navigator maps.
      local map = vim.keymap.set
      map('n', '<C-h>', '<cmd>TmuxNavigateLeft<cr>', { silent = true })
      map('n', '<C-j>', '<cmd>TmuxNavigateDown<cr>', { silent = true })
      map('n', '<C-k>', '<cmd>TmuxNavigateUp<cr>', { silent = true })
      map('n', '<C-l>', '<cmd>TmuxNavigateRight<cr>', { silent = true })
    end,
  },
}
