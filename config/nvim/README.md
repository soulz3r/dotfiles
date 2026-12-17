# CVIM

Shared Neovim configuration for Arch Linux, FreeBSD, and Termux, targeting Neovim 0.12+.
All three platforms use the same files, keymaps, plugins, and native LSP setup. Termux-specific behavior is limited to available system tools and clipboard integration.

- Mini.files is the file explorer. No NvimTree.
- Native LSP APIs (vim.lsp.config / vim.lsp.enable). No Mason.
- C/C++ and project workflows are provided by `soulz3r/yap.nvim`, including C23 scaffolding, include formatting, clangd, LLDB/CodeLLDB, CMake and CTest.
- Telescope, Blink.cmp, friendly-snippets, Treesitter, DAP, Gitsigns, Diffview, Trouble, Lualine, Bufferline and Markdown rendering.
- MinMax Phosphor is the sole colorscheme and loads directly at startup.
- Colorizer previews hexadecimal and CSS color values; nvim-ufo provides LSP/indent folding.
- Editing defaults follow SalarAlo: 8-column hard tabs, relative numbers, cursorline, marker folds, and no wrapping.
- Telescope uses the native FZF sorter, smart paths, ignored build/vendor folders, and quickfix/Trouble mappings.
- DAP supports both lldb-dap and CodeLLDB.
- Godot external-editor server integration and Typst preview are available when their external tools are installed.
- Typst commands: `:TypstCompile`, `:TypstPreview`, and `:TypstPreviewStop` (`<leader>tC`, `<leader>tP`, `<leader>tS`).

## Arch dependencies

Install system tools with pacman: `sudo pacman -S --needed neovim git ripgrep fd clang llvm lldb cmake ninja fmt make bash-language-server lua-language-server`.
Neovim enables `bashls`, `lua_ls`, and `clangd` through its native LSP API. Completion is provided by Blink.cmp, with capabilities shared with the native LSP clients. The packages above provide all three executables (`bash-language-server`, `lua-language-server`, and `clangd`, supplied by the `clang` package). Install optional servers separately when needed, such as pyright, rust-analyzer, typescript-language-server, and tinymist. For Telescope FZF, install make and a C compiler. For Typst preview, install typst, tinymist, and websocat. Godot integration expects Godot to use the project-local `godothost` Neovim server.

For Markdown preview, install Node.js/npm. lazy.nvim bootstraps itself and installs plugin specs on first launch. The dotfiles installer installs the shared Tree-sitter parser set after Lazy finishes its `:TSUpdate` build, avoiding overlapping parser-install operations. External tools remain system-managed; Mason is intentionally not used.

## Configuration layout

```text
init.lua
lua/
├── core/       # Options, keymaps, autocmds, startup, lifecycle
├── helpers/    # Shared icons and Mini.files configuration
├── plugins/    # lazy.nvim plugin specifications
└── ui/         # Floats, diagnostics, messages, and UI settings
tests/          # Startup and regression checks
```

The entrypoint loads these modules directly. There is no additional configuration namespace or startup wrapper.

## Termux dependencies

The repository's Termux terminal profile installs Neovim, Git, Clang, LLDB,
Make, CMake, Node.js, and Python. Clang provides `clangd`, so the shared native
LSP configuration enables C and C++ support there as it does on desktop systems.
The native Telescope FZF sorter is included when both a Make implementation
and a C compiler are available. Minimal Termux installations without that
toolchain use Telescope's built-in Lua sorter instead.

Termux clipboard access uses the explicit `+` register mappings. Install the
Termux:API companion Android app and grant its permissions for system clipboard
integration.
