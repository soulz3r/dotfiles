return {
  {
    "soulz3r/yap.nvim",
    lazy = false,
    dependencies = {
      "nvim-telescope/telescope.nvim",
      "nvim-telescope/telescope-project.nvim",
      "mfussenegger/nvim-dap",
      "neovim/nvim-lspconfig",
      "hrsh7th/cmp-nvim-lsp",
    },
    config = function()
      require("yap").setup({
        projects_dir = vim.fn.expand("~/Projects"),
        telescope = true,
      })
    end,
  },
}
