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

# Snapshot clients so an app that forwards to an existing process can still
# have its newly-created window identified and floated.
declare -A existing_windows=()
while IFS= read -r address; do
    [[ -n "$address" ]] && existing_windows["$address"]=1
done < <(hyprctl -j clients | jq -r '.[].address // empty')

# Quote each argument for the shell that Hyprland uses to execute the command.
printf -v command_line '%q ' "$@"
command_line="${command_line% }"

# Hyprland 0.55+ uses Lua dispatchers, not the old [float; ...] exec syntax.
# Use a Lua long string and increase its delimiter if the command contains it.
lua_level=""
while [[ "$command_line" == *"]${lua_level}]"* ]]; do
    lua_level+="="
done
lua_command="hl.dsp.exec_cmd([${lua_level}[${command_line}]${lua_level}])"
hyprctl dispatch "$lua_command" >/dev/null

# exec_cmd's PID rules cannot catch apps that forward requests to an existing
# process, so locate the new client by address and apply geometry to that client.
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
    printf 'Popup launch did not create a new Hyprland window; geometry was not applied.\n' >&2
    exit 1
fi

window="address:$new_address"
hyprctl dispatch "hl.dsp.focus({ window = '$window' })" >/dev/null
hyprctl dispatch "hl.dsp.window.float({ window = '$window', action = 'set' })" >/dev/null
hyprctl dispatch "hl.dsp.window.resize({ window = '$window', x = 900, y = 600 })" >/dev/null
hyprctl dispatch "hl.dsp.window.center({ window = '$window' })" >/dev/null
hyprctl dispatch "hl.dsp.window.set_prop({ window = '$window', prop = 'dim_around', value = '1' })" >/dev/null
