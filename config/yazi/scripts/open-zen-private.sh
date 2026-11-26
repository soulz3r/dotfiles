#!/usr/bin/env bash
set -euo pipefail

for dependency in zen-browser hyprctl jq; do
    if ! command -v "$dependency" >/dev/null 2>&1; then
        printf 'Required command not found: %s\n' "$dependency" >&2
        exit 127
    fi
done

if [[ $# -lt 1 ]]; then
    printf 'No file was passed to Zen Browser\n' >&2
    exit 2
fi

# Use a dedicated profile that always runs in private-browsing mode.
profile_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zen-yazi-private"
mkdir -p "$profile_dir"

cat > "$profile_dir/user.js" <<'PREFS'
user_pref("browser.privatebrowsing.autostart", true);
PREFS

# Record existing Zen windows so we can wait for the specific window opened below.
mapfile -t existing_windows < <(
    hyprctl clients -j |
        jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address'
)

# Force a new browser window. Yazi stays suspended in its Kitty window until
# this specific Zen window closes, even if Zen itself is already running.
zen-browser --profile "$profile_dir" --new-window "$@" >/dev/null 2>&1 &

zen_address=""
for _ in {1..60}; do
    while IFS= read -r address; do
        [[ -z "$address" ]] && continue

        already_open=false
        for existing in "${existing_windows[@]}"; do
            if [[ "$address" == "$existing" ]]; then
                already_open=true
                break
            fi
        done

        if [[ "$already_open" == false ]]; then
            zen_address="$address"
            break
        fi
    done < <(
        hyprctl clients -j |
            jq -r '.[] | select((.class // "" | ascii_downcase | test("zen"))) | .address'
    )

    [[ -n "$zen_address" ]] && break
    sleep 0.5
done

if [[ -z "$zen_address" ]]; then
    printf 'Zen did not open a new Hyprland window within 30 seconds.\n' >&2
    exit 1
fi

# Apply popup geometry only to the window opened by this Yazi script.
# Other Zen windows, including those launched from the app launcher, are untouched.
hyprctl dispatch setfloating "address:$zen_address" >/dev/null
hyprctl dispatch resizewindowpixel "exact 900 600,address:$zen_address" >/dev/null
hyprctl dispatch centerwindow "address:$zen_address" >/dev/null

# Keep the Yazi opener alive until this exact Zen window is closed.
while hyprctl clients -j |
    jq -e --arg address "$zen_address" 'any(.[]; .address == $address)' >/dev/null
do
    sleep 1
done
