#!/usr/bin/env bash
set -euo pipefail

application_dirs=("${XDG_DATA_HOME:-$HOME/.local/share}/applications")
IFS=: read -r -a data_dirs <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
for data_dir in "${data_dirs[@]}"; do
    application_dirs+=("$data_dir/applications")
done

entries="$(
    find "${application_dirs[@]}" -type f -name '*.desktop' -print0 2>/dev/null |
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
        if [[ -n "$name" ]]; then
            printf '%s\t%s\n' "$name" "$desktop_file"
        fi
    done | sort -fu -t "$(printf '\t')" -k1,1
)" || true

[[ -n "$entries" ]] || exit 0
selected="$(
    printf '%s\n' "$entries" |
        fzf --no-bold --layout=reverse --height=100% --info=hidden \
            --color='fg:#9acb78,bg:#090d08,fg+:#c4e6a0,bg+:#24391d,hl:#79a85b,hl+:#c4e6a0,pointer:#c4e6a0,prompt:#d6a45d,info:#58734a,marker:#efc477' \
            --prompt='> ' --delimiter='\t' --with-nth=1 --accept-nth=2
)" || exit 0

[[ -n "$selected" ]] || exit 0

desktop_id=""
for applications_dir in "${application_dirs[@]}"; do
    if [[ "$selected" == "$applications_dir/"* ]]; then
        desktop_id="${selected#"$applications_dir/"}"
        desktop_id="${desktop_id//\//-}"
        desktop_id="${desktop_id%.desktop}"
        break
    fi
done

if [[ -z "$desktop_id" ]]; then
    printf 'Could not resolve desktop entry ID: %s\n' "$selected" >&2
    exit 1
fi

# Detach the desktop launcher from Kitty. The selected application owns its
# own lifetime; closing this terminal must not terminate the application.
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/app-launcher"
mkdir -p "$state_dir"
setsid -f gtk-launch "$desktop_id" >>"$state_dir/launcher.log" 2>&1
