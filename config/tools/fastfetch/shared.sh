#!/usr/bin/env sh

# Center the logo itself, then let Fastfetch render directly to the terminal.
# Do not pipe Fastfetch output: its top-logo layout uses cursor positioning.
fastfetch() {
    if [ "$#" -gt 0 ]; then
        command fastfetch "$@"
        return $?
    fi

    logo_source="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/logo.txt"
    columns=$(tput cols 2>/dev/null) || columns=80
    case "$columns" in
        ''|*[!0-9]*) columns=80 ;;
    esac

    logo_width=0
    while IFS= read -r line || [ -n "$line" ]; do
        line_width=$(printf '%s\n' "$line" | sed 's/\$[1-9]//g' | wc -m)
        line_width=$((line_width - 1))
        if [ "$line_width" -gt "$logo_width" ]; then
            logo_width=$line_width
        fi
    done < "$logo_source"

    left_padding=$(((columns - logo_width) / 2))
    [ "$left_padding" -ge 0 ] || left_padding=0

    centered_logo=$(mktemp "${TMPDIR:-/tmp}/fastfetch-logo.XXXXXX") || {
        command fastfetch \
            --logo-type file \
            --logo "$logo_source" \
            --logo-position top \
            --pipe false
        return $?
    }

    while IFS= read -r line || [ -n "$line" ]; do
        printf '%*s%s\n' "$left_padding" "" "$line"
    done < "$logo_source" > "$centered_logo"

    command fastfetch \
        --logo-type file \
        --logo "$centered_logo" \
        --logo-position top \
        --pipe false
    result=$?

    rm -f "$centered_logo"
    return "$result"
}
