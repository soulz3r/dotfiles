#!/usr/bin/env sh

if command -v pkg >/dev/null 2>&1; then
    pki() { pkg install "$@"; }
    pkr() { pkg uninstall "$@"; }
    pks() { pkg search "$@"; }
    pku() { pkg update "$@"; }
    pkup() { pkg upgrade "$@"; }
    pkl() { pkg list-installed "$@"; }
    pkinfo() { pkg show "$@"; }
    pkc() { pkg clean "$@"; }
fi

if command -v pacman >/dev/null 2>&1; then
    alias paci='sudo pacman -S'
    alias pacr='sudo pacman -Rns'
    alias pacs='pacman -Ss'
    alias pacu='sudo pacman -Syu'
    alias paclist='pacman -Qe'
    alias pacinfo='pacman -Si'
fi

if command -v apt >/dev/null 2>&1; then
    alias apti='apt install'
    alias aptr='apt remove'
    alias aptp='apt purge'
    alias apts='apt search'
    alias aptu='apt update'
    alias aptup='apt upgrade'
    alias aptl='apt list --installed'
    alias aptshow='apt show'
fi

if [ -n "${TERMUX_VERSION:-}" ]; then
    alias pud='pkg update'
    alias pul='apt list --upgradable'
    alias pug='pkg upgrade -y'
fi
