#!/usr/bin/env bash
set -euo pipefail

[[ $# -gt 0 && -n "$1" ]] || {
    printf 'Usage: %s COMMAND [ARG... ]\n' "$0" >&2
    exit 2
}

for dependency in hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || {
        printf 'Floating popup launch requires %s.\n' "$dependency" >&2
        exit 127
    }
done

# Snapshot clients so the newly-created window can be focused after mapping.
declare -A existing_windows=()
while IFS= read -r address; do
    [[ -n "$address" ]] && existing_windows["$address"]=1
done < <(hyprctl -j clients | jq -r '.[].address // empty')

# Quote each argument for the shell that Hyprland uses to execute the command.
printf -v command_line '%q ' "$@"
command_line="${command_line% }"

# Keep ordinary application popups at 900x600. Selected utilities can scale
# against the focused monitor without relying on a fixed display resolution.
popup_width=900
popup_height=600
monitor_x=0
monitor_y=0
if [[ -n "${POPUP_SCALE:-}" ]]; then
    [[ "$POPUP_SCALE" =~ ^[0-9]+([.][0-9]+)?$ ]] &&
        jq -en --argjson scale "$POPUP_SCALE" '$scale > 0 and $scale <= 1' >/dev/null || {
            printf 'POPUP_SCALE must be greater than 0 and no more than 1.\n' >&2
            exit 2
        }

    if ! read -r monitor_x monitor_y popup_width popup_height < <(
        hyprctl -j monitors |
            jq -er --argjson scale "$POPUP_SCALE" '
                ([.[] | select(.focused == true)][0] // .[0]) |
                select(. != null) |
                "\(.x) \(.y) \(((if (.transform % 2) == 1 then .height else .width end) / .scale * $scale) | floor) \(((if (.transform % 2) == 1 then .width else .height end) / .scale * $scale) | floor)"
            '
    ); then
        printf 'Could not read the focused monitor geometry.\n' >&2
        exit 1
    fi
fi

# Optional fixed dimensions override monitor-derived sizing for a specific popup.
if [[ -n "${POPUP_WIDTH:-}" || -n "${POPUP_HEIGHT:-}" ]]; then
    [[ "${POPUP_WIDTH:-}" =~ ^[0-9]+$ && "${POPUP_HEIGHT:-}" =~ ^[0-9]+$ ]] || {
        printf 'POPUP_WIDTH and POPUP_HEIGHT must both be positive integers.\n' >&2
        exit 2
    }
    popup_width="$POPUP_WIDTH"
    popup_height="$POPUP_HEIGHT"
fi

if [[ -n "${POPUP_SCALE:-}" ]]; then
    [[ "$monitor_x" =~ ^-?[0-9]+$ && "$monitor_y" =~ ^-?[0-9]+$ &&
        "$popup_width" =~ ^[0-9]+$ && "$popup_height" =~ ^[0-9]+$ ]] || {
        printf 'Could not determine geometry from the focused monitor.\n' >&2
        exit 1
    }
fi

# Let Hyprland create the application directly as a floating popup.
lua_level=""
while [[ "$command_line" == *"]${lua_level}]"* ]]; do
    lua_level+="="
done
lua_command="hl.dsp.exec_cmd([${lua_level}[$command_line]${lua_level}], { float = true, size = { $popup_width, $popup_height }, center = true, dim_around = true })"
hyprctl dispatch "$lua_command" >/dev/null

# Focus the window created by this popup launch.
new_address=""
for ((attempt = 0; attempt < 80; attempt++)); do
    while IFS= read -r address; do
        if [[ -n "$address" && -z "${existing_windows[$address]+x}" ]]; then
            new_address="$address"
            break
        fi
    done < <(hyprctl -j clients | jq -r '.[].address // empty')

    [[ -n "$new_address" ]] && break
    sleep 0.1
done

if [[ -z "$new_address" ]]; then
    printf 'Popup launch did not create a new Hyprland window.\n' >&2
    exit 1
fi

hyprctl dispatch "hl.dsp.focus({ window = 'address:$new_address' })" >/dev/null

# Apply monitor-derived geometry to this exact client, not whichever window
# happens to be active when the asynchronous popup finishes mapping.
if [[ "${POPUP_FILL:-0}" == 1 ]]; then
    hyprctl dispatch "resizewindowpixel exact $popup_width $popup_height,address:$new_address" >/dev/null
    hyprctl dispatch "movewindowpixel exact $monitor_x $monitor_y,address:$new_address" >/dev/null
fi
