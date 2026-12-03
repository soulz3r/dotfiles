#!/usr/bin/env sh

if [ -n "${TERMUX_VERSION:-}" ]; then
    # Keep Termux on the lightweight Neovim profile.
    export NVIM_APPNAME=nvim-termux

    # The Termux launcher provided here is specifically for Bash.
    if [ -n "${BASH_VERSION:-}" ] && [ -f "$HOME/.termux/shell-integration/termux-launcher.bash" ]; then
        . "$HOME/.termux/shell-integration/termux-launcher.bash"
    fi

    alias pud='pkg update'
    alias pul='apt list --upgradable'
    alias pug='pkg upgrade -y'

    pki() { pkg install "$@"; }
    pks() { pkg search "$@"; }
fi
