#!/usr/bin/env bash
set -euo pipefail

get_spotify_address() {
    hyprctl clients -j |
        jq -r '[.[] | select((.class // "" | ascii_downcase) == "spotify")][0].address // empty'
}

address="$(get_spotify_address)"

if [[ -z "$address" ]]; then
    # Support both native/AUR and Flatpak desktop entries.
    (gtk-launch spotify || gtk-launch com.spotify.Client) >/dev/null 2>&1 &

    # Wait for Spotify's window to appear.
    for _ in {1..80}; do
        sleep 0.1
        address="$(get_spotify_address)"
        [[ -n "$address" ]] && break
    done
fi

if [[ -z "$address" ]]; then
    exit 1
fi

# Always place the window on the dedicated workspace before toggling it.
# This also fixes windows launched before the Spotify window rule was loaded.
hyprctl dispatch movetoworkspace "special:spotify,address:$address" >/dev/null
hyprctl dispatch togglespecialworkspace spotify
