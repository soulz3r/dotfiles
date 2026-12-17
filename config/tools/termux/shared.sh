#!/usr/bin/env sh

if [ -n "${TERMUX_VERSION:-}" ]; then
    # Neovim uses the same shared configuration as desktop systems.
    # Clear only the retired profile name left by older shell sessions.
    if [ "${NVIM_APPNAME:-}" = "nvim-termux" ]; then
        unset NVIM_APPNAME
    fi

    # The Termux launcher provided here is specifically for Bash.
    if [ -n "${BASH_VERSION:-}" ] && [ -f "$HOME/.termux/shell-integration/termux-launcher.bash" ]; then
        . "$HOME/.termux/shell-integration/termux-launcher.bash"
    fi

fi
