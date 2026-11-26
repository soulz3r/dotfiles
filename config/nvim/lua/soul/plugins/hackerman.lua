local M = {
  {
    "bjarneo/hackerman.nvim",
    dependencies = { "bjarneo/aether.nvim" },
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd.colorscheme("hackerman")
    end,
  },
}

return M
