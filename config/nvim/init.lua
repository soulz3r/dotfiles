-- Enable Vim's native filetype detection, plugins, and indentation.
vim.cmd("filetype plugin indent on")

-- Minimal entrypoint. Startup orchestration lives in lua/soul/init.lua.
require("soul")
