local M = {
  {
    "nvim-mini/mini.files",
    dependencies = { "nvim-mini/mini.icons" },
    keys = {
      {
        "<leader>e",
        function()
          require("mini.files").open(vim.fn.getcwd())
        end,
        desc = "Open Mini.files",
      },
    },
    config = function()
      require("soul.core.helpers.mini.files").setup()
    end,
  },
  { "nvim-mini/mini.icons", event = "VeryLazy", opts = {} },
  { "nvim-mini/mini.pairs", event = "InsertEnter", opts = {} },
  { "nvim-mini/mini.ai", event = { "BufReadPost", "BufNewFile" }, opts = {} },
  { "nvim-mini/mini.surround", event = { "BufReadPost", "BufNewFile" }, opts = {} },
}

return M
