#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEST_ROOT"' EXIT

# Linking helpers use the shared installer UI in production. Keep these tests
# independent from terminal rendering and capture only their exit behavior.
ui_heading() { :; }
ui_step() { :; }
ui_success() { :; }
ui_info() { :; }
ui_warn() { :; }
ui_error() { :; }
ui_kv() { :; }
ui_divider() { :; }

export HOME="$TEST_ROOT/home"
export XDG_CONFIG_HOME="$TEST_ROOT/config"
export PROJECT_ROOT="$ROOT"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

source "$ROOT/utils/common"
source "$ROOT/utils/symlinks"

CONFIG_DIR="$ROOT/config"
CONFIG_HOME="$XDG_CONFIG_HOME"

declare -F link_i3 >/dev/null || {
    printf 'FAIL link_i3 is not defined after sourcing utils/symlinks\n' >&2
    exit 1
}

link_i3
link_xinitrc
[[ -L "$HOME/.xinitrc" ]] || { printf 'FAIL Xinit startup file was not linked\\n' >&2; exit 1; }
[[ "$(readlink "$HOME/.xinitrc")" == "$CONFIG_DIR/i3/xinitrc" ]] || { printf 'FAIL Xinit startup link points to the wrong source\\n' >&2; exit 1; }
[[ -L "$CONFIG_HOME/i3/config" ]] || {
    printf 'FAIL i3 config was not linked\n' >&2
    exit 1
}
[[ "$(readlink "$CONFIG_HOME/i3/config")" == "$CONFIG_DIR/i3/config" ]] || {
    printf 'FAIL i3 config points to the wrong source\n' >&2
    exit 1
}
[[ -L "$CONFIG_HOME/i3/scripts/audio" ]] || {
    printf 'FAIL i3 helper scripts were not linked\n' >&2
    exit 1
}

link_i3
link_xinitrc
[[ -L "$HOME/.xinitrc" ]]
[[ -L "$CONFIG_HOME/i3/config" ]] || {
    printf 'FAIL repeated i3 linking damaged the configuration\n' >&2
    exit 1
}

printf 'PASS i3 linker is defined, links nested files, and is idempotent\n'
