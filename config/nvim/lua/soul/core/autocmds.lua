local M = {}

function M.setup()
  local group = vim.api.nvim_create_augroup("CVIMCore", { clear = true })

  vim.api.nvim_create_autocmd({ "FocusGained", "TermLeave" }, {
    group = group,
    command = "checktime",
  })

  vim.api.nvim_create_autocmd("TextYankPost", {
    group = group,
    callback = function()
      vim.hl.on_yank({ higroup = "Visual", timeout = 80 })
    end,
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = { "gitcommit", "markdown", "text" },
    callback = function()
      vim.opt_local.wrap = true
    end,
  })

  -- Use shfmt for explicit = formatting in shell buffers only.
  -- Other filetypes keep their normal Vim/Neovim behavior.
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = { "sh", "bash" },
    callback = function()
      vim.opt_local.equalprg = "shfmt -ln bash"
    end,
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = { "help", "qf", "man" },
    callback = function(args)
      vim.keymap.set("n", "q", "<cmd>close<CR>", {
        buffer = args.buf,
        silent = true,
        desc = "Close utility window",
      })
    end,
  })
end

return M
