#!/usr/bin/env sh

# Center the logo and information as one column. Fastfetch's top-logo layout
# starts its modules at the current cursor column, so keep newline handling
# from resetting that column while Fastfetch renders.
fastfetch() {
    if [ "$#" -gt 0 ]; then
        command fastfetch "$@"
        return $?
    fi

    logo_source="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/logo.txt"
    columns=$(tput cols 2>/dev/null) || columns=80
    case "$columns" in
        ''|*[!0-9]*|0) columns=80 ;;
    esac

    # The desktop profile's widest current module is about 42 cells. Termux's
    # memory/storage values need a little more room.
    info_width=42
    [ -n "${PREFIX:-}" ] && info_width=40

    logo_width=0
    while IFS= read -r line || [ -n "$line" ]; do
        line_width=$(printf '%s\n' "$line" | sed 's/\$[1-9]//g' | wc -m)
        line_width=$((line_width - 1))
        if [ "$line_width" -gt "$logo_width" ]; then
            logo_width=$line_width
        fi
    done < "$logo_source"

    [ "$info_width" -ge "$logo_width" ] || info_width=$logo_width
    left_padding=$(((columns - info_width) / 2))
    [ "$left_padding" -ge 0 ] || left_padding=0
    logo_padding=$(((info_width - logo_width) / 2))

    centered_logo=$(mktemp "${TMPDIR:-/tmp}/fastfetch-logo.XXXXXX") || {
        command fastfetch \
            --logo-type file \
            --logo "$logo_source" \
            --logo-position top \
            --pipe false
        return $?
    }

    while IFS= read -r line || [ -n "$line" ]; do
        printf '%*s%s\n' "$logo_padding" "" "$line"
    done < "$logo_source" > "$centered_logo"

    # Fastfetch prints the top logo and modules using line feeds. Disable
    # ONLCR so each line keeps the same horizontal origin.
    if [ -t 1 ] && [ -r /dev/tty ] && [ -w /dev/tty ]; then
        saved_tty=$(stty -g < /dev/tty 2>/dev/null) || saved_tty=
        if [ -n "$saved_tty" ] && stty -onlcr < /dev/tty 2>/dev/null; then
            printf '\033[%sG' "$((left_padding + 1))"
            command fastfetch \
                --logo-type file \
                --logo "$centered_logo" \
                --logo-position top \
                --pipe false
            result=$?
            stty "$saved_tty" < /dev/tty 2>/dev/null
            printf '\r'
        else
            command fastfetch \
                --logo-type file \
                --logo "$centered_logo" \
                --logo-position top \
                --pipe false
            result=$?
        fi
    else
        command fastfetch \
            --logo-type file \
            --logo "$centered_logo" \
            --logo-position top \
            --pipe false
        result=$?
    fi

    rm -f "$centered_logo"
    return "$result"
}
