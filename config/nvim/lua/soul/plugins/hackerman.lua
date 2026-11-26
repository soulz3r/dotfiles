local M = {
  {
    "bjarneo/hackerman.nvim",
    dependencies = { "bjarneo/aether.nvim" },
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd.colorscheme("hackerman")

      local highlights = {
        Normal = { fg = "#ddf7ff", bg = "#05060c" },
        NormalNC = { fg = "#ddf7ff", bg = "#05060c" },
        SignColumn = { bg = "#05060c" },
        EndOfBuffer = { fg = "#6a6e95", bg = "#05060c" },

        NormalFloat = { fg = "#ddf7ff", bg = "#080911" },
        FloatBorder = { fg = "#1a1d2b", bg = "#080911" },
        Pmenu = { fg = "#ddf7ff", bg = "#080911" },
        PmenuSel = { fg = "#ddf7ff", bg = "#1a1d2b" },

        StatusLine = { fg = "#ddf7ff", bg = "#080911" },
        StatusLineNC = { fg = "#6a6e95", bg = "#080911" },
      }

      for group, colors in pairs(highlights) do
        vim.api.nvim_set_hl(0, group, colors)
      end
    end,
  },
}

return M
