#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || ! -f "$1" ]]; then
    exit 1
fi

clear
tput cup 0 0

cleanup() {
    kitten icat --clear >/dev/null 2>&1 || true
    printf '\033[?25h'
    clear
}
trap cleanup EXIT INT TERM

# Display the image, then wait silently for one key.
kitten icat --fit both --scale-up --align center --loop -1 "$1"
IFS= read -rsn1
