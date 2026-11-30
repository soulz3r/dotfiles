# CVIM

Full-featured Arch Neovim configuration for Neovim 0.12+.

- Mini.files is the file explorer. No NvimTree.
- Native LSP APIs (vim.lsp.config / vim.lsp.enable). No Mason.
- C development uses clangd, clang-format and LLDB DAP.
- Telescope, nvim-cmp, LuaSnip, Treesitter, DAP, Gitsigns, Diffview, Trouble, Lualine, Bufferline and Markdown rendering.
- C project commands: :CBuild, :CRun, :CClean, :CFormat.

## Arch dependencies

Install system tools with pacman: neovim git ripgrep fd clang llvm lldb cmake make.
Install optional language servers separately when needed, such as lua-language-server, pyright, rust-analyzer and typescript-language-server.

For Markdown preview, install Node.js/npm. lazy.nvim bootstraps itself and installs plugin specs on first launch. Treesitter installs parsers through its plugin. External tools remain system-managed; Mason is intentionally not used.
