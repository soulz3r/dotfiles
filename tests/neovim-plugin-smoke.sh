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

printf '== Desktop Neovim profile ==\n'
nvim --headless "+Lazy! sync" +qa
nvim --headless \
    "+lua local telescope = require('telescope'); telescope.load_extension('fzf'); assert(telescope.extensions.fzf, 'native FZF extension did not load')" \
    +qa
printf 'PASS desktop Telescope FZF native extension\n'

printf '== Termux Neovim profile ==\n'
NVIM_APPNAME=nvim-termux nvim --headless "+Lazy! sync" +qa
NVIM_APPNAME=nvim-termux nvim --headless "+lua assert(require('telescope'), 'Telescope failed to load')" +qa
printf 'PASS Termux Telescope startup\n'
