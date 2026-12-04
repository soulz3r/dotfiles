#!/usr/bin/env sh

if command -v fd >/dev/null 2>&1; then
    alias fdh='fd --hidden'
    alias fda='fd --hidden --no-ignore'
    alias fdi='fd --type=f'
    alias fdd='fd --type=d'
fi
