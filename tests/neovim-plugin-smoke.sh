#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEST_ROOT"' EXIT

export HOME="$TEST_ROOT/home"
export XDG_CONFIG_HOME="$ROOT/config"
export XDG_DATA_HOME="$TEST_ROOT/data"
export XDG_STATE_HOME="$TEST_ROOT/state"
export XDG_CACHE_HOME="$TEST_ROOT/cache"
mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME"

command -v nvim >/dev/null 2>&1 || { printf 'SKIP Neovim plugin smoke test: nvim is unavailable\n'; exit 0; }

printf '== Shared Neovim configuration ==\n'
nvim --headless "+Lazy! sync" +qa
nvim --headless \
    "+lua local parsers = {'c', 'lua', 'vim', 'vimdoc', 'bash', 'query', 'markdown', 'markdown_inline', 'json', 'yaml', 'toml', 'html', 'css', 'javascript', 'typescript', 'python', 'rust', 'cmake', 'make', 'gdscript', 'typst', 'haskell'}; local process = require('nvim-treesitter').install(parsers); local result = process:wait(300000); assert(result and result.code == 0, 'Tree-sitter parser installation failed')" \
    +qa
nvim --headless \
    "+lua local telescope = require('telescope'); local path = vim.fn.stdpath('data') .. '/lazy/telescope-fzf-native.nvim/build/libfzf.so'; if vim.fn.filereadable(path) == 1 then local ok, err = pcall(telescope.load_extension, 'fzf'); assert(ok, err) end" \
    +qa
printf 'PASS shared Neovim configuration and available Telescope FZF extension\n'
