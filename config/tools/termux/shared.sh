#!/usr/bin/env sh

if [ -n "${TERMUX_VERSION:-}" ]; then
    # Keep Termux on the lightweight Neovim profile.
    export NVIM_APPNAME=nvim-termux

    # The Termux launcher provided here is specifically for Bash.
    if [ -n "${BASH_VERSION:-}" ] && [ -f "$HOME/.termux/shell-integration/termux-launcher.bash" ]; then
        . "$HOME/.termux/shell-integration/termux-launcher.bash"
    fi

fi
