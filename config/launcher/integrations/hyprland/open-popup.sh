#!/usr/bin/env bash
set -euo pipefail

[[ $# -gt 0 && -n "$1" ]] || { printf 'Usage: %s COMMAND [ARG...]\n' "$0" >&2; exit 2; }
for dependency in hyprctl jq; do
  command -v "$dependency" >/dev/null 2>&1 || { printf 'Floating popup launch requires %s.\n' "$dependency" >&2; exit 127; }
done

declare -A existing_windows=()
while IFS= read -r address; do [[ -n "$address" ]] && existing_windows["$address"]=1; done < <(hyprctl -j clients | jq -r '.[].address // empty')
printf -v command_line '%q ' "$@"
command_line="${command_line% }"
width="${POPUP_WIDTH:-900}"; height="${POPUP_HEIGHT:-600}"
x="${POPUP_X:-0}"; y="${POPUP_Y:-0}"
center="${POPUP_CENTER:-true}"; focus="${POPUP_FOCUS:-true}"; dim="${POPUP_DIM_AROUND:-true}"; floating="${POPUP_FLOAT:-true}"
for value in "$width" "$height"; do [[ "$value" =~ ^[1-9][0-9]*$ ]] || { printf 'Popup dimensions must be positive integers.\n' >&2; exit 2; }; done
[[ "$x" =~ ^-?[0-9]+$ && "$y" =~ ^-?[0-9]+$ ]] || { printf 'Popup coordinates must be integers.\n' >&2; exit 2; }
[[ "$center" == true || "$center" == false ]] || exit 2
[[ "$focus" == true || "$focus" == false ]] || exit 2
[[ "$dim" == true || "$dim" == false ]] || exit 2
[[ "$floating" == true || "$floating" == false ]] || exit 2
lua_level=""
while [[ "$command_line" == *"]${lua_level}]"* ]]; do lua_level+="="; done
lua_command="hl.dsp.exec_cmd([${lua_level}[$command_line]${lua_level}], { float = $floating, size = { $width, $height }, center = $center, dim_around = $dim })"
hyprctl dispatch "$lua_command" >/dev/null
new_address=""
for ((attempt = 0; attempt < 80; attempt++)); do
  while IFS= read -r address; do
    if [[ -n "$address" && -z "${existing_windows[$address]+x}" ]]; then new_address="$address"; break; fi
  done < <(hyprctl -j clients | jq -r '.[].address // empty')
  [[ -n "$new_address" ]] && break
  sleep 0.1
done
[[ -n "$new_address" ]] || { printf 'Popup launch did not create a new Hyprland window.\n' >&2; exit 1; }
if [[ "${POPUP_FILL:-0}" == 1 ]]; then
  hyprctl dispatch "resizewindowpixel exact $width $height,address:$new_address" >/dev/null
  hyprctl dispatch "movewindowpixel exact $x $y,address:$new_address" >/dev/null
fi
if [[ "$focus" == true ]]; then hyprctl dispatch "hl.dsp.focus({ window = 'address:$new_address' })" >/dev/null; fi
