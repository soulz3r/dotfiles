# CVIM

Full-featured Arch Neovim configuration for Neovim 0.12+.

- Mini.files is the file explorer. No NvimTree.
- Native LSP APIs (vim.lsp.config / vim.lsp.enable). No Mason.
- C development uses clangd, clang-format and LLDB DAP.
- Telescope, nvim-cmp, LuaSnip, Treesitter, DAP, Gitsigns, Diffview, Trouble, Lualine, Bufferline and Markdown rendering.
- Theme registry with persistent selection and cycling: :Theme, :ThemeNext, :ThemePrev.
- Colorizer previews hexadecimal and CSS color values; nvim-ufo provides LSP/indent folding.
- C project commands: :CNewProject, :CBuild, :CRun, :CClean, :CFormat, :CIncludeFormat.
- C include directives are sorted and grouped automatically before saving C source/header files. Add // noincludeformat as the first non-blank line to opt out for a file.

## C project generator

Run :CNewProject project_name from the directory where you want the new project created. It generates a C23 project with CMake:

- CMakeLists.txt with compile_commands.json export and compiler warnings.
- include/project_name.h
- src/main.c and src/project_name.c
- .gitignore and README.md

Build and run with:

    cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug
    cmake --build build
    ./build/bin/project_name

## Arch dependencies

Install system tools with pacman: neovim git ripgrep fd clang llvm lldb cmake make.
Install optional language servers separately when needed, such as lua-language-server, pyright, rust-analyzer and typescript-language-server.

For Markdown preview, install Node.js/npm. lazy.nvim bootstraps itself and installs plugin specs on first launch. Treesitter installs parsers through its plugin. External tools remain system-managed; Mason is intentionally not used.
