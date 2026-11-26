#!/usr/bin/env bash
set -euo pipefail

get_spotify_address() {
    hyprctl clients -j |
        jq -r '[.[] | select((.class // "" | ascii_downcase) == "spotify")][0].address // empty'
}

get_spotify_workspace() {
    hyprctl clients -j |
        jq -r '[.[] | select((.class // "" | ascii_downcase) == "spotify")][0].workspace.name // empty'
}

# If the Spotify scratchpad is already visible, hide it without touching
# the running Spotify process.
active_workspace="$(hyprctl activeworkspace -j | jq -r '.name // empty')"
if [[ "$active_workspace" == "special:spotify" ]]; then
    address="$(get_spotify_address)"
    if [[ -n "$address" ]]; then
        hyprctl dispatch togglespecialworkspace spotify
        exit 0
    fi
fi

address="$(get_spotify_address)"

if [[ -z "$address" ]]; then
    # Launch Spotify only when no existing window/process is available.
    # Support both native/AUR and Flatpak desktop entries.
    (gtk-launch spotify || gtk-launch com.spotify.Client) >/dev/null 2>&1 &

    for _ in {1..80}; do
        sleep 0.1
        address="$(get_spotify_address)"
        [[ -n "$address" ]] && break
    done
fi

if [[ -z "$address" ]]; then
    printf 'Spotify window did not appear.\n' >&2
    exit 1
fi

# Reuse the existing window. Only move it if it is not already on the
# Spotify scratchpad, then show that workspace.
spotify_workspace="$(get_spotify_workspace)"
if [[ "$spotify_workspace" != "special:spotify" ]]; then
    hyprctl dispatch movetoworkspace "special:spotify,address:$address" >/dev/null
fi

hyprctl dispatch togglespecialworkspace spotify
