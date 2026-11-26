#!/usr/bin/env bash
set -euo pipefail

[[ $# -gt 0 && -n "$1" ]] || {
    printf 'Usage: %s COMMAND [ARG... ]\n' "$0" >&2
    exit 2
}

cleanup_dir="${POPUP_CLEANUP_DIR:-}"
cleanup_deferred=0

cleanup_popup_profile() {
    if [[ -n "$cleanup_dir" && "$cleanup_deferred" != 1 ]]; then
        rm -rf -- "$cleanup_dir"
    fi
}
trap cleanup_popup_profile EXIT

for dependency in hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || {
        printf 'Floating popup launch requires %s.\n' "$dependency" >&2
        exit 127
    }
done

# Snapshot clients so apps that forward requests to an existing process can
# still have their newly-created window identified as a fallback.
declare -A existing_windows=()
while IFS= read -r address; do
    [[ -n "$address" ]] && existing_windows["$address"]=1
done < <(hyprctl -j clients | jq -r '.[].address // empty')

# Quote each argument for the shell that Hyprland uses to execute the command.
printf -v command_line '%q ' "$@"
command_line="${command_line% }"

# Hyprland 0.57 can apply window rules as part of exec_cmd. This makes ordinary
# child-process windows floating and centered on their first map, avoiding the
# visible tiled -> floating transition.
lua_level=""
while [[ "$command_line" == *"]${lua_level}]"* ]]; do
    lua_level+="="
done
lua_command="hl.dsp.exec_cmd([${lua_level}[${command_line}]${lua_level}], { float = true, size = { 900, 600 }, center = true, dim_around = true })"
hyprctl dispatch "$lua_command" >/dev/null

# exec_cmd associates its rules with the spawned PID. Apps that hand off to an
# already-running process can bypass those rules, so retain a targeted fallback
# for the newly-created client in that case.
new_address=""
new_window=""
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

window="address:$new_address"
new_window="$(hyprctl -j clients | jq -c --arg address "$new_address" '.[] | select(.address == $address)')"

# Only apply post-map geometry when PID-based launch rules did not catch the
# client. The normal path arrives already floating at the requested geometry.
if [[ "$(jq -r '.floating // false' <<<"$new_window")" != true ]]; then
    hyprctl dispatch "hl.dsp.focus({ window = '$window' })" >/dev/null
    hyprctl dispatch "hl.dsp.window.float({ window = '$window', action = 'set' })" >/dev/null
    hyprctl dispatch "hl.dsp.window.resize({ window = '$window', x = 900, y = 600 })" >/dev/null
    hyprctl dispatch "hl.dsp.window.center({ window = '$window' })" >/dev/null
    hyprctl dispatch "hl.dsp.window.set_prop({ window = '$window', prop = 'dim_around', value = '1' })" >/dev/null
fi

# Keep an isolated browser profile only for the lifetime of its window.
# The browser PID is the client owner, so its exit is the cleanup boundary.
if [[ -n "$cleanup_dir" ]]; then
    new_pid="$(jq -r '.pid // empty' <<<"$new_window")"
    if [[ "$new_pid" =~ ^[0-9]+$ ]]; then
        (
            while kill -0 "$new_pid" 2>/dev/null; do
                sleep 2
            done
            rm -rf -- "$cleanup_dir"
        ) </dev/null >/dev/null 2>&1 &
        cleanup_deferred=1
    fi
fi

# Focus the exact client after either the first-map path or fallback path.
hyprctl dispatch "hl.dsp.focus({ window = '$window' })" >/dev/null
