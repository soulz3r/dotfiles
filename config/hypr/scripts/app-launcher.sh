#!/usr/bin/env bash
set -euo pipefail

entries="$(
    find "$HOME/.local/share/applications" /usr/share/applications -type f -name '*.desktop' -print0 2>/dev/null |
    while IFS= read -r -d '' desktop_file; do
        name="$(awk '
            /^\[Desktop Entry\]$/ { in_entry = 1; next }
            /^\[/ { in_entry = 0 }
            in_entry && /^Name=/ && name == "" { sub(/^Name=/, ""); name = $0 }
            in_entry && /^NoDisplay=true$/ { hidden = 1 }
            in_entry && /^Hidden=true$/ { hidden = 1 }
            in_entry && /^Terminal=true$/ { terminal = 1 }
            in_entry && /^Type=/ && $0 != "Type=Application" { wrong_type = 1 }
            in_entry && /^Exec=/ { has_exec = 1 }
            END { if (name != "" && !hidden && !terminal && !wrong_type && has_exec) print name }
        ' "$desktop_file")"
        [[ -n "$name" ]] && printf '%s\t%s\n' "$name" "$desktop_file"
    done | sort -fu -t "$(printf '\t')" -k1,1
)"

[[ -n "$entries" ]] || exit 0
selected="$(
    printf '%s\n' "$entries" |
        fzf --no-color --no-bold --layout=reverse --height=100% --info=hidden \
            --prompt='> ' --delimiter='\t' --with-nth=1 --accept-nth=2
)" || exit 0

if [[ -n "$selected" ]]; then
    desktop_id="$(basename "$selected" .desktop)"
    gtk-launch "$desktop_id"
fi
