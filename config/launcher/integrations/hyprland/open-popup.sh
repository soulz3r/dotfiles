#!/usr/bin/env bash
set -euo pipefail

[[ $# -gt 0 && -n "$1" ]] || { printf 'Usage: %s COMMAND [ARG...]\n' "$0" >&2; exit 2; }
for dependency in hyprctl jq; do
  command -v "$dependency" >/dev/null 2>&1 || { printf 'Application launch requires %s.\n' "$dependency" >&2; exit 127; }
done

declare -A existing_windows=()
while IFS= read -r address; do
  [[ -n "$address" ]] && existing_windows["$address"]=1
done < <(hyprctl -j clients | jq -r '.[].address // empty')

printf -v command_line '%q ' "$@"
command_line="${command_line% }"
floating="${POPUP_FLOAT:-true}"
fullscreen="${POPUP_FULLSCREEN:-false}"
width="${POPUP_WIDTH:-900}"
height="${POPUP_HEIGHT:-600}"
center="${POPUP_CENTER:-true}"
focus="${POPUP_FOCUS:-true}"
dim="${POPUP_DIM_AROUND:-true}"
workspace="${POPUP_WORKSPACE:-}"

[[ "$floating" == true || "$floating" == false ]] || { printf 'POPUP_FLOAT must be true or false.\n' >&2; exit 2; }
[[ "$fullscreen" == true || "$fullscreen" == false ]] || { printf 'POPUP_FULLSCREEN must be true or false.\n' >&2; exit 2; }
[[ "$focus" == true || "$focus" == false ]] || exit 2
[[ "$center" == true || "$center" == false ]] || exit 2
[[ "$dim" == true || "$dim" == false ]] || exit 2

if [[ "$fullscreen" == true ]]; then
  [[ "$floating" == true ]] || { printf 'POPUP_FULLSCREEN requires POPUP_FLOAT=true.\n' >&2; exit 2; }
  read -r monitor_width monitor_height < <(
    hyprctl -j monitors |
      jq -er '.[] | select(.focused == true) | "\(.width) \(.height)"'
  ) || {
    printf 'Could not determine the focused monitor dimensions.\n' >&2
    exit 1
  }

  # Keep a thin, even margin around the floating window.
  width=$((monitor_width * 99 / 100))
  height=$((monitor_height * 99 / 100))
fi

if [[ "$floating" == true ]]; then
  [[ "$width" =~ ^[1-9][0-9]*$ && "$height" =~ ^[1-9][0-9]*$ ]] || {
    printf 'Floating window dimensions must be positive integers.\n' >&2
    exit 2
  }
fi
[[ -z "$workspace" || "$workspace" =~ ^[a-z0-9][a-z0-9_-]*$ ]] || {
  printf 'Invalid special workspace name.\n' >&2
  exit 2
}

lua_level=""
while [[ "$command_line" == *"]${lua_level}]"* ]]; do lua_level+="="; done
if [[ "$floating" == true ]]; then
  lua_command="hl.dsp.exec_cmd([${lua_level}[$command_line]${lua_level}], { float = true, size = { $width, $height }, center = $center, dim_around = $dim })"
else
  lua_command="hl.dsp.exec_cmd([${lua_level}[$command_line]${lua_level}])"
fi
hyprctl dispatch "$lua_command" >/dev/null

new_address=""
wait_attempts="${POPUP_WAIT_ATTEMPTS:-120}"
[[ "$wait_attempts" =~ ^[1-9][0-9]*$ && "$wait_attempts" -le 300 ]] || {
  printf 'POPUP_WAIT_ATTEMPTS must be between 1 and 300.\n' >&2
  exit 2
}
for ((attempt = 0; attempt < wait_attempts; attempt++)); do
  while IFS= read -r address; do
    if [[ -n "$address" && -z "${existing_windows[$address]+x}" ]]; then
      new_address="$address"
      break
    fi
  done < <(hyprctl -j clients | jq -r '.[].address // empty')
  [[ -n "$new_address" ]] && break
  sleep 0.1
done
[[ -n "$new_address" ]] || { printf 'Application launch did not create a new Hyprland window.\n' >&2; exit 1; }

# Lua-mode dispatch requires Lua dispatcher expressions. The exec_cmd call
# above already applies float, size, center and dim rules to this new window.
if [[ -n "$workspace" ]]; then
  hyprctl dispatch "hl.dsp.focus({ window = 'address:$new_address' })" >/dev/null
  hyprctl dispatch "hl.dsp.window.move({ workspace = 'special:$workspace', follow = true })" >/dev/null

  if ! hyprctl -j clients | jq -e --arg address "$new_address" --arg ws "special:$workspace" \
      'any(.[]; .address == $address and .workspace.name == $ws)' >/dev/null; then
    printf 'Application window was created but could not be moved into special:%s.\n' "$workspace" >&2
    exit 1
  fi
elif [[ "$focus" == true ]]; then
  hyprctl dispatch "hl.dsp.focus({ window = 'address:$new_address' })" >/dev/null
fi
