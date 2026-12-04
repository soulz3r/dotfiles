#!/usr/bin/env sh

if command -v pkg >/dev/null 2>&1; then
    _pkg_privileged() {
        if [ -n "${TERMUX_VERSION:-}" ] || [ "$(id -u)" -eq 0 ]; then
            pkg "$@"
        elif command -v doas >/dev/null 2>&1; then
            doas pkg "$@"
        elif command -v sudo >/dev/null 2>&1; then
            sudo pkg "$@"
        else
            printf "Package changes require root, doas, or sudo.\n" >&2
            return 1
        fi
    }

    pki() { _pkg_privileged install "$@"; }
    pkr() { _pkg_privileged uninstall "$@"; }
    pks() { pkg search "$@"; }
    pku() { _pkg_privileged update "$@"; }
    pkup() { _pkg_privileged upgrade "$@"; }
    pkl() { pkg list-installed "$@"; }
    pkinfo() { pkg show "$@"; }
    pkc() { _pkg_privileged clean "$@"; }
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
