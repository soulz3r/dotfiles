#!/usr/bin/env sh

# Fastfetch's interactive renderer owns terminal cursor positioning. Use its
# plain-text pipe mode for module data, then center the complete composition
# with render.awk. This keeps layout independent of Fastfetch's cursor logic.
fastfetch() {
    if [ "$#" -gt 0 ]; then
        command fastfetch "$@"
        return $?
    fi

    if [ ! -t 1 ]; then
        command fastfetch
        return $?
    fi

    (
        config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch"
        logo_source="$config_dir/logo.txt"
        renderer="$config_dir/render.awk"

        if [ ! -r "$logo_source" ] || [ ! -r "$renderer" ]; then
            command fastfetch
            exit $?
        fi

        temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/fastfetch.XXXXXX") || {
            command fastfetch
            exit $?
        }
        info_file="$temp_dir/info.txt"

        command fastfetch --pipe true --logo none --key-width 0 > "$info_file"
        result=$?
        if [ "$result" -ne 0 ]; then
            rm -rf "$temp_dir"
            command fastfetch
            exit $?
        fi

        columns=$(tput cols 2>/dev/null) || columns=80
        case "$columns" in
            ''|*[!0-9]*|0) columns=80 ;;
        esac

        # AWK must count UTF-8 glyphs as terminal cells, not as encoded bytes.
        render_locale=
        charmap=$(locale charmap 2>/dev/null)
        case "$charmap" in
            UTF-8|UTF8)
                render_locale=current
                ;;
            *)
                render_locale=$(locale -a 2>/dev/null |
                    awk 'tolower($0) ~ /utf-?8/ { print; exit }')
                ;;
        esac

        if [ -z "$render_locale" ]; then
            rm -rf "$temp_dir"
            command fastfetch
            exit $?
        fi

        if [ "$render_locale" = current ]; then
            awk -v logo_file="$logo_source" -v columns="$columns" \
                -f "$renderer" "$info_file"
            result=$?
        else
            LC_CTYPE="$render_locale" awk \
                -v logo_file="$logo_source" \
                -v columns="$columns" \
                -f "$renderer" "$info_file"
            result=$?
        fi

        rm -rf "$temp_dir"
        exit "$result"
    )
}
