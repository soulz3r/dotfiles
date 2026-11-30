#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ "${1:-}" == "--queue" ]]; then
  queue_file="${2:?missing queue file}"
  workers="${3:-4}"
  [[ "$workers" =~ ^[1-9][0-9]*$ ]] || workers=4

  if [[ -s "$queue_file" ]]; then
    xargs -r -P "$workers" -d '\n' -I '{}' \
      bash "$SCRIPT_DIR/prefetch.sh" --item '{}' < "$queue_file"
  fi

  rm -f -- "$queue_file"
  exit 0
fi

[[ "${1:-}" == "--item" ]] || exit 2
row="${2:-}"
IFS=$'\t' read -r video_id _ <<<"$row"
[[ -n "${video_id:-}" ]] || exit 0

cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zplay"
metadata_dir="$cache_dir/metadata"
thumbnail_dir="$cache_dir/thumbnails"
lock_dir="$cache_dir/locks/$video_id.lock"
mkdir -p -- "$metadata_dir" "$thumbnail_dir" "$cache_dir/locks"

# Avoid duplicate work when consecutive searches contain the same video.
mkdir "$lock_dir" 2>/dev/null || exit 0
trap 'rmdir -- "$lock_dir" 2>/dev/null || true' EXIT

metadata="$metadata_dir/$video_id.json"
if [[ ! -s "$metadata" ]]; then
  temporary_metadata="$(mktemp "$metadata_dir/$video_id.XXXXXX")"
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
    exit 0
  fi
fi

image="$thumbnail_dir/$video_id.jpg"
[[ -s "$image" ]] && exit 0

thumbnail_url="$(jq -r '.thumbnail // empty' "$metadata")"
temporary_image="$(mktemp "$thumbnail_dir/$video_id.XXXXXX")"

if [[ -n "$thumbnail_url" ]] &&
  curl -fsSL --retry 1 --connect-timeout 5 "$thumbnail_url" -o "$temporary_image"; then
  mv -f -- "$temporary_image" "$image"
elif curl -fsSL --retry 1 --connect-timeout 5 \
  "https://i.ytimg.com/vi/$video_id/hqdefault.jpg" -o "$temporary_image"; then
  mv -f -- "$temporary_image" "$image"
else
  rm -f -- "$temporary_image"
fi
