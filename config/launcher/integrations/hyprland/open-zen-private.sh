#!/usr/bin/env bash
set -euo pipefail
browser="${LAUNCHER_BROWSER:-zen-browser}"
for dependency in "$browser" hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || { printf 'Hyprland browser opener requires: %s\n' "$dependency" >&2; exit 127; }
done
[[ $# -gt 0 ]] || { printf 'No file was passed to the browser opener.\n' >&2; exit 2; }
profile_dir="${XDG_DATA_HOME:-$HOME/.local/share}/launcher/zen-private"
mkdir -p -- "$profile_dir"
chmod 700 -- "$profile_dir"
cat >"$profile_dir/user.js" <<'PREFS'
user_pref("browser.privatebrowsing.autostart", true);
PREFS
mapfile -t existing_windows < <(hyprctl clients -j | jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address')
"$browser" --profile "$profile_dir" --new-window "$@" >/dev/null 2>&1 &
browser_pid=$!
browser_address=""
for _ in {1..80}; do
    while IFS= read -r address; do
        [[ -n "$address" ]] || continue
        already_open=false
        for existing in "${existing_windows[@]}"; do
            [[ "$address" == "$existing" ]] && already_open=true
        done
        if [[ "$already_open" == false ]]; then browser_address="$address"; break; fi
    done < <(hyprctl clients -j | jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address')
    [[ -n "$browser_address" ]] && break
    kill -0 "$browser_pid" 2>/dev/null || true
    sleep 0.25
done
[[ -n "$browser_address" ]] || { printf 'The browser window could not be identified.\n' >&2; exit 1; }
hyprctl dispatch setfloating "address:$browser_address" >/dev/null
hyprctl dispatch resizewindowpixel "exact 900 600,address:$browser_address" >/dev/null
# centerwindow operates on the active window, so focus the identified browser first.
hyprctl dispatch focuswindow "address:$browser_address" >/dev/null
hyprctl dispatch centerwindow >/dev/null
while hyprctl clients -j | jq -e --arg address "$browser_address" 'any(.[]; .address == $address)' >/dev/null; do sleep 0.5; done
