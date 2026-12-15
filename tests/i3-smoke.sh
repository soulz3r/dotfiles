#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
pass() { printf 'PASS %s\n' "$*"; }
fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

for script in config/i3/scripts/*; do
    [[ -f "$script" ]] || continue
    sh -n "$script" || fail "shell syntax: $script"
done
pass "i3 helper shell syntax"

grep -Fq 'set $ws1 "1:term"' config/i3/config || fail "workspace 1 is missing"
grep -Fq 'set $ws10 "10"' config/i3/config || fail "workspace 10 is missing"
grep -Fq 'format = " 󰥔 %I:%M %p "' config/i3/i3status.conf || fail "i3 clock must use 12-hour AM/PM time"
grep -Fq 'min_width = 132' config/i3/i3status.conf || fail "i3 clock must have a stable centered block width"
grep -Fq 'align = "center"' config/i3/i3status.conf || fail "i3 clock text must be centered within its block"
[[ $(grep -n 'set \$ws1 ' config/i3/config | cut -d: -f1) -lt $(grep -n 'bindsym \$mod+1 workspace' config/i3/config | cut -d: -f1) ]] || fail "workspace variables must precede bindings"
grep -Fq 'scripts/session' config/i3/config || fail "session startup is missing"
grep -Fq 'scripts/audio' config/i3/config || fail "cross-platform audio helper is missing"
grep -Fq 'scripts/power-menu' config/i3/config || fail "power menu is missing"
grep -Fq 'dunstctl history-pop' config/i3/config || fail "notification history shortcut is missing"
grep -Fq 'animations = (' config/i3/picom-balanced.conf || fail "Picom animations are missing"
grep -Fq 'preset = "appear"' config/i3/picom-balanced.conf || fail "window open animation is missing"
grep -Fq 'backend = "xrender"' config/i3/picom-compat.conf || fail "XRender fallback is missing"
grep -Fq 'compositor" set compat' config/i3/config || fail "compatibility profile shortcut is missing"
grep -Fq 'backend = "glx"' config/i3/picom-performance.conf || fail "GLX performance profile is missing"
grep -Fq 'mixer vol=+5%' config/i3/scripts/audio || fail "FreeBSD mixer volume support is missing"
grep -Fq 'mixer vol.mute=toggle' config/i3/scripts/audio || fail "FreeBSD mixer mute support is missing"
pass "i3 feature configuration"

if command -v i3 >/dev/null 2>&1; then
    i3 -C -c "$ROOT/config/i3/config" || fail "i3 config parser"
    pass "i3 config parser"
else
    printf 'SKIP i3 parser (i3 is not installed)\n'
fi
if command -v rofi >/dev/null 2>&1; then
    rofi -dump-config -config "$ROOT/config/i3/rofi/config.rasi" >/dev/null || fail "Rofi config parser"
    rofi -dump-theme -theme "$ROOT/config/i3/rofi/minmax-phosphor.rasi" >/dev/null || fail "Rofi theme parser"
    pass "Rofi theme parser"
else
    printf 'SKIP Rofi parser (rofi is not installed)\n'
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
export XDG_CONFIG_HOME="$HOME/.config"
export CONFIG_DIR="$ROOT/config"
export PROJECT_ROOT="$ROOT"
mkdir -p "$HOME" "$XDG_CONFIG_HOME/i3"
printf 'keep me\n' > "$XDG_CONFIG_HOME/i3/local.conf"
printf 'old user config\n' > "$XDG_CONFIG_HOME/i3/config"
ui_success() { :; }
ui_warn() { :; }
ui_info() { :; }
ui_error() { :; }
ask_yes_no() { return 0; }
source "$ROOT/utils/symlinks"
link_i3 || fail "i3 config merge"
[[ -L "$XDG_CONFIG_HOME/i3/config" ]] || fail "managed i3 config was not linked"
[[ "$(cat "$XDG_CONFIG_HOME/i3/local.conf")" == "keep me" ]] || fail "unmanaged i3 file was overwritten"
backup="$(find "$XDG_CONFIG_HOME/i3" -maxdepth 1 -name 'config.backup.*' -print -quit)"
[[ -n "$backup" ]] || fail "existing i3 config was not backed up"
[[ "$(cat "$backup")" == "old user config" ]] || fail "backup content is incorrect"
link_i3 || fail "idempotent i3 config merge"
pass "safe, idempotent i3 config linking"
