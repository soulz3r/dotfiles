#!/usr/bin/env sh

# Center the complete Fastfetch block as one unit. Every line receives the
# same left offset, preserving the logo and module alignment.
fastfetch() {
    if [ "$#" -gt 0 ]; then
        command fastfetch "$@"
        return $?
    fi

    if [ ! -t 1 ]; then
        command fastfetch
        return $?
    fi

    local columns
    columns="$(tput cols 2>/dev/null || printf '%s' "\${COLUMNS:-80}")"
    case "$columns" in
        ''|*[!0-9]*) columns=80 ;;
    esac

    command fastfetch --logo-type file \
        --logo "\${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/logo.txt" \
        --logo-position top --pipe false |
    awk -v columns="$columns" '
        {
            lines[NR] = $0
            visible = $0
            gsub(/\033\[[0-9;?]*[ -\/]*[@-~]/, "", visible)
            widths[NR] = length(visible)
            if (widths[NR] > maximum) maximum = widths[NR]
        }
        END {
            padding = int((columns - maximum) / 2)
            if (padding < 0) padding = 0
            for (i = 1; i <= NR; i++)
                printf "%*s%s\n", padding, "", lines[i]
        }
    '
}
