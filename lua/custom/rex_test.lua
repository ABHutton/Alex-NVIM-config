--- vim-test strategy that runs commands in a Rex pane, the Rex equivalent of
--- herdr_test.lua / tuios_test.lua. Rex sets no $TMUX, so vimux isn't usable
--- there either (E117: Unknown function: VimuxRunCommand).
---
--- The runner pane is split below Neovim's own pane ($REX_BLOCK) at 20% of the
--- height, without taking focus, and reused until it's closed.
local M = {}

local runner_pane = nil
-- Directory the runner pane's shell was last moved to; nil = unknown.
local runner_cwd = nil

local function rex(args)
  local cmd = { 'rex' }
  vim.list_extend(cmd, args)
  local output = vim.fn.system(cmd)
  return vim.v.shell_error == 0, output
end

local function pane_exists(id)
  local ok = rex { 'block', 'inspect', id }
  return ok
end

local function open_runner_pane()
  local cwd = vim.fn.getcwd()
  local ok, output = rex {
    'split',
    '-b', vim.env.REX_BLOCK,
    '--split', 'below',
    '--ratio', '20',
    '--focus=false',
    '--label', 'vim-test',
    '-c', cwd,
    '--json',
  }
  if not ok then
    vim.notify('rex: failed to open test pane\n' .. output, vim.log.levels.ERROR)
    return nil
  end
  local decoded_ok, decoded = pcall(vim.json.decode, output)
  if not (decoded_ok and decoded.block_ids and decoded.block_ids[1]) then
    vim.notify('rex: unexpected split output\n' .. output, vim.log.levels.ERROR)
    return nil
  end
  runner_cwd = cwd
  return decoded.block_ids[1]
end

local function ensure_runner_pane()
  if runner_pane and pane_exists(runner_pane) then
    return runner_pane
  end
  runner_cwd = nil
  runner_pane = open_runner_pane()
  return runner_pane
end

local function send(pane, cmd)
  -- Test commands are relative to Neovim's cwd, which can change after the
  -- pane was opened (:cd), so move the runner shell along with it.
  local cwd = vim.fn.getcwd()
  if cwd ~= runner_cwd then
    cmd = 'cd ' .. vim.fn.shellescape(cwd) .. ' && ' .. cmd
  end
  local ok = rex { 'send', '-b', pane, cmd .. '\n' }
  if ok then
    runner_cwd = cwd
  end
  return ok
end

--- Registered as `vim.g['test#custom_strategies'].rex`.
function M.strategy(cmd)
  local pane = ensure_runner_pane()
  if not pane then
    return
  end

  if not send(pane, cmd) then
    -- The runner pane died between the existence check and the send (e.g.
    -- the user closed it by hand); open a fresh one and retry once.
    runner_pane = nil
    pane = ensure_runner_pane()
    if pane then
      send(pane, cmd)
    end
  end
end

return M
