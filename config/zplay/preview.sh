#!/usr/bin/env bash
set -u

row="${1:-}"
IFS=$'\t' read -r video_id result_title result_channel result_duration <<<"$row"
[[ -n "${video_id:-}" ]] || exit 0

cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zplay"
metadata_dir="$cache_dir/metadata"
thumbnail_dir="$cache_dir/thumbnails"
mkdir -p -- "$metadata_dir" "$thumbnail_dir"

metadata="$metadata_dir/$video_id.json"
if [[ ! -s "$metadata" ]]; then
  temporary_metadata="$(mktemp "$metadata_dir/$video_id.XXXXXX")" || exit 0
  if yt-dlp \
    --no-warnings \
    --no-playlist \
    --skip-download \
    --dump-single-json \
    "https://www.youtube.com/watch?v=$video_id" \
    >"$temporary_metadata" 2>/dev/null &&
    jq -e '.id and .title' "$temporary_metadata" >/dev/null 2>&1; then
    mv -f -- "$temporary_metadata" "$metadata"
  else
    rm -f -- "$temporary_metadata"
  fi
fi

title="$result_title"
channel="$result_channel"
duration="$result_duration"
description=""
thumbnail_url=""

if [[ -s "$metadata" ]]; then
  title="$(jq -r '.title // empty' "$metadata")"
  channel="$(jq -r '.channel // .uploader // empty' "$metadata")"
  duration="$(jq -r '.duration_string // (if .duration then ((.duration | tostring) + "s") else "LIVE / unknown" end)' "$metadata")"
  description="$(jq -r '.description // empty' "$metadata")"
  thumbnail_url="$(jq -r '.thumbnail // empty' "$metadata")"
fi

title="${title:-$result_title}"
channel="${channel:-$result_channel}"
duration="${duration:-$result_duration}"

image="$thumbnail_dir/$video_id.jpg"
if [[ ! -s "$image" ]]; then
  temporary_image="$(mktemp "$thumbnail_dir/$video_id.XXXXXX")" || exit 0

  if [[ -n "$thumbnail_url" ]] &&
    curl -fsSL --retry 1 --connect-timeout 5 "$thumbnail_url" -o "$temporary_image"; then
    mv -f -- "$temporary_image" "$image"
  elif curl -fsSL --retry 1 --connect-timeout 5 \
    "https://i.ytimg.com/vi/$video_id/hqdefault.jpg" -o "$temporary_image"; then
    mv -f -- "$temporary_image" "$image"
  else
    rm -f -- "$temporary_image"
    image=""
  fi
fi

columns="${FZF_PREVIEW_COLUMNS:-60}"
lines="${FZF_PREVIEW_LINES:-30}"
image_lines=$((columns * 9 / 16))
(( image_lines > 18 )) && image_lines=18
(( image_lines > lines - 9 )) && image_lines=$((lines - 9))
(( image_lines < 4 )) && image_lines=4

if [[ -n "$image" && -s "$image" ]] &&
  command -v kitten >/dev/null 2>&1 &&
  [[ -n "${KITTY_WINDOW_ID:-}" ]]; then
  kitten icat \
    --clear \
    --transfer-mode=stream \
    --unicode-placeholder \
    --stdin=no \
    --place="${columns}x${image_lines}@0x0" \
    "$image" 2>/dev/null || true
else
  printf '\033[2mThumbnail unavailable (Kitty graphics required).\033[0m\n\n'
fi

printf '\033[1;32m%s\033[0m\n' "$title"
printf '\033[2m%s  ·  %s\033[0m\n\n' "$channel" "$duration"
printf '\033[1;36mDESCRIPTION\033[0m\n'

if [[ -n "$description" ]]; then
  description_lines=$((lines - image_lines - 5))
  (( description_lines < 3 )) && description_lines=3
  printf '%s\n' "$description" | fold -s -w "$((columns > 8 ? columns - 2 : columns))" | head -n "$description_lines"
else
  printf 'Description unavailable.\n'
fi
