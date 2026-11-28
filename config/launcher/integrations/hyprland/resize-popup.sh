#!/usr/bin/env bash
set -euo pipefail

[[ $# -ge 9 ]] || {
  printf 'Usage: %s WINDOW_CLASS TITLE KITTY_SOCKET WIDTH HEIGHT X Y PIXEL_WIDTH PIXEL_HEIGHT [ATTEMPTS] [INTERVAL] [FOCUS]\n' "$0" >&2
  exit 2
}
for dependency in hyprctl jq kitten; do
  command -v "$dependency" >/dev/null 2>&1 || { printf 'Popup geometry requires %s.\n' "$dependency" >&2; exit 127; }
done
class="$1"; title="$2"; socket="$3"; width="$4"; height="$5"; x="$6"; y="$7"; pixel_width="$8"; pixel_height="$9"
attempts="${10:-12}"; interval="${11:-0.1}"; focus="${12:-true}"
[[ "$width" =~ ^[1-9][0-9]*$ && "$height" =~ ^[1-9][0-9]*$ && "$pixel_width" =~ ^[1-9][0-9]*$ && "$pixel_height" =~ ^[1-9][0-9]*$ && "$x" =~ ^-?[0-9]+$ && "$y" =~ ^-?[0-9]+$ && "$attempts" =~ ^[1-9][0-9]*$ ]] || {
  printf 'Invalid popup geometry or retry settings.\n' >&2; exit 2;
}
address=""
for ((attempt = 0; attempt < attempts; attempt++)); do
  address="$(hyprctl -j clients | jq -r --arg class "$class" --arg title "$title" '
    [ .[] | select((.mapped // true) == true and ((.class // "") == $class or (.initialClass // "") == $class or (.initialTitle // "") == $title)) ] | last | .address // empty
  ' 2>/dev/null || true)"
  if [[ -n "$address" ]]; then
    kitten @ --to="unix:$socket" resize-os-window --action=resize --unit=pixels --width "$pixel_width" --height "$pixel_height" >/dev/null 2>&1 || true
    hyprctl dispatch "resizewindowpixel exact $width $height,address:$address" >/dev/null 2>&1 || true
    hyprctl dispatch "movewindowpixel exact $x $y,address:$address" >/dev/null 2>&1 || true
    if [[ "$focus" == true ]]; then hyprctl dispatch "hl.dsp.focus({ window = 'address:$address' })" >/dev/null 2>&1 || true; fi
  fi
  sleep "$interval"
done
[[ -n "$address" ]] || { printf 'Could not find mapped popup window: %s\n' "$class" >&2; exit 1; }
