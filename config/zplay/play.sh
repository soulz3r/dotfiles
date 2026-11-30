#!/usr/bin/env bash
set -Eeuo pipefail

die() {
  printf 'zplay: %s\n' "$*" >&2
  exit 1
}

video_id="${1:-}"
[[ "$video_id" =~ ^[A-Za-z0-9_-]{11}$ ]] || die "invalid YouTube video ID"

hints_pid="${ZPLAY_HINTS_PID:-}"
resume_hints() {
  if [[ "$hints_pid" =~ ^[0-9]+$ ]]; then
    kill -CONT "$hints_pid" 2>/dev/null || true
  fi
}
if [[ "$hints_pid" =~ ^[0-9]+$ ]]; then
  kill -STOP "$hints_pid" 2>/dev/null || true
fi
trap resume_hints EXIT

video_url="https://www.youtube.com/watch?v=$video_id"

video_outputs="$(mpv --vo=help 2>&1 || true)"
if ! grep -Eq '(^|[[:space:]])kitty([[:space:]]|$)' <<<"$video_outputs"; then
  printf 'zplay: this mpv build does not provide Kitty video output (--vo=kitty).\n' >/dev/tty
  printf 'Install an mpv build with Kitty graphics support to play inside this window.\n' >/dev/tty
  read -r -n 1 -s -p 'Press any key to return to search...' </dev/tty
  printf '\n' >/dev/tty
  exit 0
fi

# mpv uses Kitty's graphics protocol in this same terminal. fzf remains alive
# underneath the execute action and is redrawn when mpv exits.
mpv --vo=kitty --profile=sw-fast -- "$video_url" </dev/tty
