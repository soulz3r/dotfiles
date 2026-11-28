#!/usr/bin/env bash
set -u

row="${1:-}"
IFS=$'\t' read -r video_id result_title result_channel result_duration <<<"$row"
[[ -n "${video_id:-}" ]] || exit 0

cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zplay"
metadata_dir="$cache_dir/metadata"
thumbnail_dir="$cache_dir/thumbnails"
metadata="$metadata_dir/$video_id.json"
image="$thumbnail_dir/$video_id.jpg"

title="$result_title"
channel="$result_channel"
duration="$result_duration"
description=""

# Preview is deliberately cache-only. Network work happens in prefetch.sh.
if [[ -s "$metadata" ]]; then
  title="$(jq -r '.title // empty' "$metadata")"
  channel="$(jq -r '.channel // .uploader // empty' "$metadata")"
  duration="$(jq -r '.duration_string // (if .duration then ((.duration | tostring) + "s") else "LIVE / unknown" end)' "$metadata")"
  description="$(jq -r '.description // empty' "$metadata")"
fi

title="${title:-$result_title}"
channel="${channel:-$result_channel}"
duration="${duration:-$result_duration}"

columns="${FZF_PREVIEW_COLUMNS:-60}"
lines="${FZF_PREVIEW_LINES:-30}"

# Keep enough rows below the thumbnail for the title, metadata and description.
# Kitty's placement size is measured in terminal cells, not pixels. A 16:9
# image therefore uses roughly 9/32 as many rows as it has columns.
image_lines=$((columns * 9 / 32))
(( image_lines > lines - 8 )) && image_lines=$((lines - 8))
(( image_lines < 4 )) && image_lines=4
(( lines < 13 )) && image_lines=$((lines / 2))

image_rendered=false

if [[ -s "$image" ]] &&
  command -v kitten >/dev/null 2>&1 &&
  [[ -n "${KITTY_WINDOW_ID:-}" ]]; then
  display_image="$image"

  # Normalize unusual thumbnail aspect ratios (especially vertical Shorts
  # covers) to a consistent 16:9 frame. ImageMagick remains optional.
  normalized_dir="$cache_dir/thumbnails/normalized"
  normalized_image="$normalized_dir/$video_id.jpg"
  if command -v magick >/dev/null 2>&1 || command -v convert >/dev/null 2>&1; then
    mkdir -p "$normalized_dir"
    if [[ ! -s "$normalized_image" || "$image" -nt "$normalized_image" ]]; then
      if command -v magick >/dev/null 2>&1; then
        magick "$image" -auto-orient -resize '1280x720^' -gravity center \
          -extent 1280x720 -strip "$normalized_image" 2>/dev/null || rm -f "$normalized_image"
      else
        convert "$image" -auto-orient -resize '1280x720^' -gravity center \
          -extent 1280x720 -strip "$normalized_image" 2>/dev/null || rm -f "$normalized_image"
      fi
    fi
    [[ -s "$normalized_image" ]] && display_image="$normalized_image"
  fi

  if kitten icat \
    --clear \
    --transfer-mode=stream \
    --unicode-placeholder \
    --stdin=no \
    --place="${columns}x${image_lines}@0x0" \
    "$display_image" 2>/dev/null; then
    image_rendered=true
  fi
fi

if [[ "$image_rendered" == true ]]; then
  # icat positions the image but does not reliably leave the text cursor below
  # its placeholder. Move it explicitly so the title cannot be hidden behind
  # the thumbnail or printed over the image.
  printf '\033[%d;1H' "$((image_lines + 1))"
else
  printf '\033[2mThumbnail is still preloading...\033[0m\n'
  printf '\n'
fi

printf '\033[1;32m%s\033[0m\n' "$title"
printf '\033[2m%s  ·  %s\033[0m\n' "$duration" "$channel"
printf '\n'
printf '\033[1;36mDESCRIPTION\033[0m\n'

if [[ -n "$description" ]]; then
  description_lines=$((lines - image_lines - 5))
  [[ "$image_rendered" == false ]] && description_lines=$((lines - 5))
  (( description_lines < 2 )) && description_lines=2
  printf '%s\n' "$description" |
    fold -s -w "$((columns > 8 ? columns - 2 : columns))" |
    head -n "$description_lines"
else
  printf 'Details are still preloading...\n'
fi
