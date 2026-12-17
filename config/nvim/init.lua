-- Neovim configuration entrypoint.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

if vim.fn.has("nvim-0.12") ~= 1 then
	error("Neovim configuration requires Neovim 0.12 or newer")
end

require("core.options").setup()
require("core.lifecycle").setup()
require("core.godot").setup()
require("core.autocmds").setup()
require("core.insert_indent").setup()
require("core.eyeliner").setup()
require("ui").setup()
require("core.keymaps").setup()
require("core.lazy").setup()

vim.g.cvim_config_loaded = true
