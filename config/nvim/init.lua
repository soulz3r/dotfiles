-- Minimal entrypoint. Startup orchestration lives in lua/soul/init.lua.
require("soul")

-- Enable Vim's native filetype plugins and indentation after configuration setup.
-- This keeps the runtime's indent/<filetype>.vim scripts in control.
vim.cmd("filetype plugin indent on")
