#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
query="${1:-}"
[[ -n "$query" ]] || exit 0

result_limit="${ZPLAY_RESULT_LIMIT:-30}"
[[ "$result_limit" =~ ^[1-9][0-9]*$ ]] || result_limit=30

tmp_file="$(mktemp "${TMPDIR:-/tmp}/zplay-search.XXXXXX")"
trap 'rm -f -- "$tmp_file"' EXIT

if ! yt-dlp \
  --no-warnings \
  --ignore-errors \
  --flat-playlist \
  --dump-json \
  --playlist-end "$result_limit" \
  "ytsearch${result_limit}:${query}" \
  >"$tmp_file" 2>/dev/null; then
  [[ -s "$tmp_file" ]] || exit 0
fi

jq -r '
  select(.id and .title)
  | [
      .id,
      ((.title // "Untitled") | gsub("[\\t\\r\\n]"; " ")),
      ((.channel // .uploader // "Unknown channel") | gsub("[\\t\\r\\n]"; " ")),
      (.duration_string // (if .duration then ((.duration | tostring) + "s") else "LIVE / unknown" end))
    ]
  | @tsv
' "$tmp_file" > "$tmp_file.results"

# Return results to fzf immediately. Full metadata and thumbnails are warmed
# in the background so moving through the list only reads local cache files.
cat "$tmp_file.results"
if [[ -s "$tmp_file.results" ]]; then
  cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zplay"
  mkdir -p -- "$cache_dir"
  queue_file="$(mktemp "$cache_dir/prefetch.XXXXXX")"
  cp -- "$tmp_file.results" "$queue_file"
  workers="${ZPLAY_PREFETCH_WORKERS:-4}"
  [[ "$workers" =~ ^[1-9][0-9]*$ ]] || workers=4
  nohup bash "$SCRIPT_DIR/prefetch.sh" --queue "$queue_file" "$workers" \
    >/dev/null 2>&1 </dev/null &
fi
