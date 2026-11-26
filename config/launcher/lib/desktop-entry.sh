#!/usr/bin/env bash
# Output: name, Hidden, NoDisplay, Type, TryExec, OnlyShowIn, NotShowIn, Terminal.
desktop_entry_metadata() {
    local file="$1"
    local locale="${LC_MESSAGES:-${LANG:-C}}"
    locale="${locale%%.*}"
    locale="${locale%%@*}"
    local language="${locale%%_*}"

    awk -v locale="$locale" -v language="$language" '
        function value_of(line) { return substr(line, index(line, "=") + 1) }
        /^\[Desktop Entry\]$/ { in_entry=1; next }
        /^\[/ { in_entry=0 }
        in_entry && index($0, "=") {
            key=substr($0, 1, index($0, "=")-1)
            value=value_of($0)
            if (key=="Name") name=value
            else if (key=="Name[" locale "]") localized_name=value
            else if (key=="Name[" language "]") language_name=value
            else if (key=="Hidden") hidden=value
            else if (key=="NoDisplay") no_display=value
            else if (key=="Type") type=value
            else if (key=="TryExec") try_exec=value
            else if (key=="OnlyShowIn") only_show_in=value
            else if (key=="NotShowIn") not_show_in=value
            else if (key=="Terminal") terminal=value
        }
        END {
            if (localized_name!="") name=localized_name
            else if (language_name!="") name=language_name
            if (name=="" || type!="Application") exit 1
            gsub(/\\s/, " ", name)
            gsub(/\\n/, " ", name)
            gsub(/\\t/, " ", name)
            printf "%s\034%s\034%s\034%s\034%s\034%s\034%s\034%s\n", name, hidden, no_display, type, try_exec, only_show_in, not_show_in, terminal
        }
    ' "$file"
}

desktop_entry_is_visible() {
    local hidden="$1" no_display="$2" try_exec="$3" only_show_in="$4" not_show_in="$5"
    local desktop current_desktop matched
    local -a desktops=() current_desktops=()

    [[ "$hidden" != true && "$no_display" != true ]] || return 1
    if [[ -n "$try_exec" ]]; then
        if [[ "$try_exec" == */* ]]; then
            [[ -x "$try_exec" ]] || return 1
        else
            command -v "$try_exec" >/dev/null 2>&1 || return 1
        fi
    fi

    # XDG_CURRENT_DESKTOP is colon-separated; OnlyShowIn/NotShowIn are
    # semicolon-separated desktop lists.
    IFS=: read -r -a current_desktops <<< "${XDG_CURRENT_DESKTOP:-}"

    if [[ -n "$only_show_in" ]]; then
        matched=false
        IFS=';' read -r -a desktops <<< "$only_show_in"
        for desktop in "${desktops[@]}"; do
            for current_desktop in "${current_desktops[@]}"; do
                [[ -n "$desktop" && "$desktop" == "$current_desktop" ]] && matched=true
            done
        done
        [[ "$matched" == true ]] || return 1
    fi

    if [[ -n "$not_show_in" ]]; then
        IFS=';' read -r -a desktops <<< "$not_show_in"
        for desktop in "${desktops[@]}"; do
            for current_desktop in "${current_desktops[@]}"; do
                [[ -n "$desktop" && "$desktop" == "$current_desktop" ]] && return 1
            done
        done
    fi

    return 0
}
