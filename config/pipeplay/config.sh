#!/usr/bin/env bash
# PipePlay defaults for the Ryzen/Radeon Hyprland desktop.
# User overrides live here and are preserved by the dotfiles installer.

DEFAULT_QUALITY=720
HWDEC_MODE="auto"
VO_CHAIN="gpu,x11"
DECODE_THREADS=4

# Filter out source formats above 30 FPS to keep decoding and bandwidth modest.
# This selects source formats; mpv still renders at the stream's native frame rate.
MAX_FPS=30
