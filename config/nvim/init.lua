-- Load Vim's native filetype and indentation scripts before startup modules.
vim.cmd("filetype plugin indent on")

-- Minimal entrypoint. Startup orchestration lives in lua/soul/init.lua.
require("soul")
