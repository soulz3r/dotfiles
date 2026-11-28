#!/usr/bin/env bash
set -u

row="${1:-}"
IFS=$'\t' read -r video_id title channel duration <<<"$row"

[[ -n "${video_id:-}" ]] || exit 0

printf '\033[1;32m%s\033[0m\n' "${title:-Untitled}"
printf '\033[2m%s  ·  %s\033[0m\n\n' "${channel:-Unknown channel}" "${duration:-Unknown duration}"

if ! command -v kitten >/dev/null 2>&1 || [[ -z "${KITTY_WINDOW_ID:-}" ]]; then
  printf 'Thumbnail preview requires Kitty graphics support.\n'
  exit 0
fi

cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zplay/thumbnails"
mkdir -p -- "$cache_dir"
image="$cache_dir/$video_id.jpg"

if [[ ! -s "$image" ]]; then
  temporary_image="$(mktemp "$cache_dir/$video_id.XXXXXX")" || exit 0
  thumbnail_url="https://i.ytimg.com/vi/$video_id/maxresdefault.jpg"

  if ! curl -fsSL --retry 1 --connect-timeout 5 "$thumbnail_url" -o "$temporary_image"; then
    thumbnail_url="https://i.ytimg.com/vi/$video_id/hqdefault.jpg"
    if ! curl -fsSL --retry 1 --connect-timeout 5 "$thumbnail_url" -o "$temporary_image"; then
      rm -f -- "$temporary_image"
      printf 'Could not load thumbnail.\n'
      exit 0
    fi
  fi

  mv -f -- "$temporary_image" "$image"
fi

columns="${FZF_PREVIEW_COLUMNS:-60}"
lines="${FZF_PREVIEW_LINES:-20}"
image_lines=$((lines - 5))

if (( image_lines < 3 )); then
  printf 'Enlarge the preview pane to see the thumbnail.\n'
  exit 0
fi

kitten icat \
  --clear \
  --transfer-mode=stream \
  --unicode-placeholder \
  --stdin=no \
  --place="${columns}x${image_lines}@0x4" \
  "$image" 2>/dev/null || {
    printf 'Kitty could not render this thumbnail.\n'
    exit 0
  }
