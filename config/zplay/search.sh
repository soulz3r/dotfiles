#!/usr/bin/env bash
set -Eeuo pipefail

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
      ((.title // "Untitled") | gsub("[\t\r\n]"; " ")),
      ((.channel // .uploader // "Unknown channel") | gsub("[\t\r\n]"; " ")),
      (.duration_string // (if .duration then ((.duration | tostring) + "s") else "LIVE / unknown" end))
    ]
  | @tsv
' "$tmp_file"
