#!/usr/bin/env sh

if command -v rg >/dev/null 2>&1; then
    alias rgi='rg --ignore-case'
    alias rga='rg --hidden --no-ignore'
    alias rgf='rg --files'
fi
