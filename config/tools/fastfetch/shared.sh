#!/usr/bin/env sh

# Fastfetch's interactive renderer owns terminal cursor positioning. Use its
# plain-text pipe mode for module data, then center the complete composition
# with render.awk. This keeps layout independent of Fastfetch's cursor logic.
if [ -n "${TERMUX_VERSION:-}" ]; then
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
        renderer="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/tools/fastfetch/render.awk"

        if [ ! -r "$logo_source" ] || [ ! -r "$renderer" ]; then
            command fastfetch
            exit $?
        fi

        temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/fastfetch.XXXXXX") || {
            command fastfetch
            exit $?
        }
        info_file="$temp_dir/info.txt"
        rendered_file="$temp_dir/rendered.txt"

        command fastfetch --pipe true --logo none --key-width 0 > "$info_file"
        result=$?
        if [ "$result" -ne 0 ] || [ ! -s "$info_file" ]; then
            rm -rf "$temp_dir"
            command fastfetch
            exit $?
        fi

        columns=$(tput cols 2>/dev/null) || columns=80
        case "$columns" in
            ''|*[!0-9]*|0) columns=80 ;;
        esac

        # The renderer counts UTF-8 continuation bytes explicitly, so its
        # layout does not depend on the host's locale or AWK's multibyte mode.
        LC_ALL=C awk \
            -v logo_file="$logo_source" \
            -v columns="$columns" \
            -f "$renderer" "$info_file" > "$rendered_file"
        result=$?

        if [ "$result" -eq 0 ]; then
            cat "$rendered_file"
            result=$?
        else
            command fastfetch
            result=$?
        fi

        rm -rf "$temp_dir"
        exit "$result"
    )
}
fi
