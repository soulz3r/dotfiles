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

# Apply floating geometry through Hyprland's exec dispatcher before the window
# maps. Zen's remote-process handoff is handled by a targeted Lua window rule below.
lua_level=""
while [[ "$command_line" == *"]${lua_level}]"* ]]; do
    lua_level+="="
done
lua_command="hl.dsp.exec_cmd([${lua_level}[${command_line}]${lua_level}], { float = true, size = { 900, 600 }, center = true, dim_around = true })"
hyprctl dispatch "$lua_command" >/dev/null

# Wait for the client created by this launch. Most applications are floated
# by the first-map exec rules above. Browsers that delegate to an existing
# process need the same popup rules applied to the mapped client by address.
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

if [[ "${LAUNCHER_POPUP_POST_MAP:-0}" == 1 ]]; then
    # Zen may hand the private-window request to its running process, so the
    # exec dispatcher cannot associate the new client with its launch PID.
    # Apply the same Hyprland Lua window effects directly to that client.
    [[ "$new_address" =~ ^0x[[:xdigit:]]+$ ]] || {
        printf 'Invalid Hyprland window address: %s\\n' "$new_address" >&2
        exit 1
    }

    lua_rule="hl.window_rule({ name = 'launcher-popup-$new_address', match = { address = '$new_address' }, float = true, center = true, size = '900 600', dim_around = true, focus_on_activate = true })"
    hyprctl dispatch "$lua_rule" >/dev/null
    hyprctl dispatch "hl.dsp.window.float({ action = 'enable', window = 'address:$new_address' })" >/dev/null
    hyprctl dispatch "hl.dsp.window.center({ window = 'address:$new_address' })" >/dev/null
fi

hyprctl dispatch "hl.dsp.focus({ window = 'address:$new_address' })" >/dev/null
