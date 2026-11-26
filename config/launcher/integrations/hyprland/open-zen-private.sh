#!/usr/bin/env bash
set -euo pipefail

browser="${LAUNCHER_BROWSER:-zen-browser}"
for dependency in "$browser" hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || { printf 'Hyprland browser opener requires: %s\n' "$dependency" >&2; exit 127; }
done
[[ $# -gt 0 ]] || { printf 'No file was passed to the browser opener.\n' >&2; exit 2; }

# Reuse the dedicated profile from the original working implementation.
# Changing this path during the launcher move silently created a different
# Zen profile, losing the previously working browser-instance behavior.
profile_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zen-yazi-private"
mkdir -p -- "$profile_dir"
cat >"$profile_dir/user.js" <<'PREFS'
user_pref("browser.privatebrowsing.autostart", true);
PREFS

mapfile -t existing_windows < <(
    hyprctl clients -j |
        jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address'
)

# Keep the proven launch command and dedicated profile used before the
# config/launcher reorganization.
"$browser" --profile "$profile_dir" --new-window "$@" >/dev/null 2>&1 &
browser_pid=$!

browser_address=""
for _ in {1..60}; do
    while IFS= read -r address; do
        [[ -n "$address" ]] || continue

        already_open=false
        for existing in "${existing_windows[@]}"; do
            if [[ "$address" == "$existing" ]]; then
                already_open=true
                break
            fi
        done

        if [[ "$already_open" == false ]]; then
            browser_address="$address"
            break
        fi
    done < <(
        hyprctl clients -j |
            jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address'
    )

    [[ -n "$browser_address" ]] && break
    sleep 0.5
done

if [[ -z "$browser_address" ]]; then
    printf 'Zen did not open a new Hyprland window within 30 seconds.\n' >&2
    exit 1
fi

# Apply geometry only to the newly created window, never regular Zen windows.
hyprctl dispatch setfloating "address:$browser_address" >/dev/null
hyprctl dispatch resizewindowpixel "exact 900 600,address:$browser_address" >/dev/null
hyprctl dispatch focuswindow "address:$browser_address" >/dev/null
hyprctl dispatch centerwindow >/dev/null

# Keep Yazi suspended until this exact popup closes.
while hyprctl clients -j |
    jq -e --arg address "$browser_address" 'any(.[]; .address == $address)' >/dev/null
do
    sleep 1
done
