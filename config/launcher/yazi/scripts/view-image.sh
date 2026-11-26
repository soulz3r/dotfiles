#!/usr/bin/env bash
set -euo pipefail

[[ $# -eq 1 && -f "$1" ]] || exit 1
command -v kitten >/dev/null 2>&1 || {
    printf 'Image preview requires Kitty (kitten icat).\n' >&2
    exit 127
}

cleanup() {
    kitten icat --clear >/dev/null 2>&1 || true
    printf '\033[?25h'
    clear
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

clear
printf '\033[?25l'
kitten icat --fit both --scale-up --align center --loop -1 "$1"
IFS= read -rsn1
