#!/usr/bin/env sh

if command -v lsd >/dev/null 2>&1; then
    alias ls='lsd --group-dirs first'
    alias ll='lsd --long --group-dirs first'
    alias la='lsd --almost-all --group-dirs first'
    alias lla='lsd --long --almost-all --group-dirs first'
    alias lt='lsd --tree --depth 2'
    alias tree='lsd --tree'
elif command -v eza >/dev/null 2>&1; then
    alias ls='eza --group-directories-first'
    alias ll='eza --long --group-directories-first'
    alias la='eza --all --group-directories-first'
    alias lla='eza --long --all --group-directories-first'
    alias lt='eza --tree --level=2'
fi
