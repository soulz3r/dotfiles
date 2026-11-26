#!/usr/bin/env bash
set -euo pipefail
for dependency in zen-browser hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || { printf 'Required command not found: %s\n' "$dependency" >&2; exit 127; }
done
[[ $# -gt 0 ]] || { printf 'No file was passed to Zen Browser\n' >&2; exit 2; }
profile_dir="\${XDG_DATA_HOME:-$HOME/.local/share}/zen-yazi-private"
mkdir -p "$profile_dir"
cat > "$profile_dir/user.js" <<'PREFS'
user_pref("browser.privatebrowsing.autostart", true);
PREFS
mapfile -t existing_windows < <(hyprctl clients -j | jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address')
zen-browser --profile "$profile_dir" --new-window "$@" >/dev/null 2>&1 &
zen_address=""
for _ in {1..60}; do
    while IFS= read -r address; do
        [[ -n "$address" ]] || continue
        already_open=false
        for existing in "\${existing_windows[@]}"; do
            if [[ "$address" == "$existing" ]]; then already_open=true; break; fi
        done
        if [[ "$already_open" == false ]]; then zen_address="$address"; break; fi
    done < <(hyprctl clients -j | jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address')
    [[ -n "$zen_address" ]] && break
    sleep 0.5
done
[[ -n "$zen_address" ]] || { printf 'Zen did not open a new window within 30 seconds.\n' >&2; exit 1; }
hyprctl dispatch setfloating "address:$zen_address" >/dev/null
hyprctl dispatch resizewindowpixel "exact 900 600,address:$zen_address" >/dev/null
hyprctl dispatch centerwindow "address:$zen_address" >/dev/null
while hyprctl clients -j | jq -e --arg address "$zen_address" 'any(.[]; .address == $address)' >/dev/null; do sleep 1; done
