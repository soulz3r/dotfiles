# CVIM

Full-featured Arch Neovim configuration for Neovim 0.12+.

## Features

- Mini.files is the file explorer; no NvimTree.
- Native LSP APIs (vim.lsp.config / vim.lsp.enable); no Mason.
- clangd, clang-format and LLDB DAP for C development.
- Telescope + fzf-native, nvim-cmp, LuaSnip and Treesitter.
- DAP UI, virtual text, Gitsigns, Diffview, Trouble, Lualine and Bufferline.
- Mini.ai, Mini.surround, Mini.move, Mini.indentscope and Mini.pairs.
- Persisted theme picker with Theme, ThemeNext and ThemePrev.
- Markdown rendering and browser preview.
- C commands: :CBuild, :CRun, :CClean, :CFormat, :CNewModule, :CExtractDefinition, :CStructInit, :CIncludeSort.

## Dependencies

The dotfiles installer installs the Arch packages needed by the default configuration, including clang/clangd, LLDB, language servers and formatters. No Mason setup is present. lazy.nvim bootstraps itself and installs plugins on first launch.

On Termux, the existing minimal setup is preserved under config/nvim-termux and selected automatically by NVIM_APPNAME.
