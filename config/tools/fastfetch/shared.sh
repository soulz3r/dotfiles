#!/usr/bin/env sh

# Fastfetch's top-logo mode stacks the logo above its modules. The wrapper
# explicitly selects the shared logo file so a stale platform config cannot
# silently fall back to a built-in logo.
fastfetch() {
    if [ "$#" -gt 0 ]; then
        command fastfetch "$@"
        return $?
    fi

    if [ ! -t 1 ]; then
        command fastfetch
        return $?
    fi

    local config_dir logo columns
    config_dir="\${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch"
    logo="$config_dir/logo.txt"

    if [ ! -r "$logo" ]; then
        printf 'Fastfetch logo not found: %s\n' "$logo" >&2
        command fastfetch --show-errors
        return $?
    fi

    columns="$(tput cols 2>/dev/null || printf '%s' "\${COLUMNS:-80}")"
    case "$columns" in
        ''|*[!0-9]*) columns=80 ;;
    esac

    # --pipe false is required because awk receives Fastfetch's output through
    # a pipe. It keeps Fastfetch's logo and colors enabled in this situation.
    command fastfetch \
        --logo-type file \
        --logo "$logo" \
        --logo-color-1 '#B8E49B' \
        --logo-position top \
        --pipe false |
    awk -v columns="$columns" '
        {
            visible = $0
            gsub(/\033\[[0-9;?]*[ -\/]*[@-~]/, "", visible)
            padding = int((columns - length(visible)) / 2)
            if (padding < 0) padding = 0
            printf "%*s%s\n", padding, "", $0
        }
    '
}
