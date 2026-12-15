#!/usr/bin/env sh

# Center Fastfetch's complete output on the current terminal width.
# Fastfetch itself supports placing the logo above its modules, but does not
# provide a general horizontal-centering option for the combined output.
fastfetch() {
    if [ "$#" -gt 0 ]; then
        command fastfetch "$@"
        return $?
    fi

    if [ ! -t 1 ]; then
        command fastfetch
        return $?
    fi

    local columns output
    columns="$(tput cols 2>/dev/null || printf '%s' "${COLUMNS:-80}")"
    case "$columns" in
        ''|*[!0-9]*) columns=80 ;;
    esac

    output="$(command fastfetch --pipe false)" || return $?
    printf '%s\n' "$output" | awk -v columns="$columns" '
        {
            visible = $0
            gsub(/\033\\[[0-9;]*m/, "", visible)
            padding = int((columns - length(visible)) / 2)
            if (padding < 0) padding = 0
            printf "%*s%s\\n", padding, "", $0
        }
    '
}
