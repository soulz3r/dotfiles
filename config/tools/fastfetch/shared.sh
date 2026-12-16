#!/usr/bin/env sh

# Let Fastfetch render directly to the terminal. Its top-logo layout uses
# cursor positioning; piping that output through a text filter corrupts the layout.
fastfetch() {
    if [ "$#" -gt 0 ]; then
        command fastfetch "$@"
        return $?
    fi

    command fastfetch \
        --logo-type file \
        --logo "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/logo.txt" \
        --logo-position top \
        --pipe false
}
