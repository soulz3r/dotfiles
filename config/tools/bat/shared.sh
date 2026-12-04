#!/usr/bin/env sh

export BAT_THEME="Minmax-Phosphor"

if command -v bat >/dev/null 2>&1; then
    export MANPAGER="sh -c 'col -bx | bat --language man --style=plain'"
    export MANROFFOPT="-c"
elif command -v batcat >/dev/null 2>&1; then
    export MANPAGER="sh -c 'col -bx | batcat --language man --style=plain'"
    export MANROFFOPT="-c"
fi
