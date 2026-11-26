local M = {}

function M.setup()
  vim.g.loaded_netrw = 1
  vim.g.loaded_netrwPlugin = 1

  vim.opt.clipboard = "unnamedplus"

  local undo_dir = vim.fn.stdpath("state") .. "/undo"
  vim.fn.mkdir(undo_dir, "p")
  vim.opt.undodir = undo_dir
  vim.opt.undofile = true
end

return M
