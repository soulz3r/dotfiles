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

grep -Fq 'set $ws1 "1: MAIN"' config/i3/config || fail "MAIN workspace label is missing"
grep -Fq 'set $ws2 "2: WEB"' config/i3/config || fail "WEB workspace label is missing"
grep -Fq 'set $ws3 "3: MUSIC"' config/i3/config || fail "MUSIC workspace label is missing"
grep -Fq 'set $ws4 "4: SOCIAL"' config/i3/config || fail "SOCIAL workspace label is missing"
grep -Fq 'assign [class="(?i)firefox"] $ws2' config/i3/config || fail "Firefox WEB assignment is missing"
! grep -Eiq 'spotify|discord|vesktop' config/i3/config || fail "unconfirmed app assignments must not be present"
! grep -Fq '󰃭' config/i3/scripts/bar-status || fail "date icon must not appear in i3bar"
! grep -Fq '%a %d %b' config/i3/scripts/bar-status || fail "date must not appear in i3bar"
grep -Fq '%I:%M %p' config/i3/scripts/bar-status || fail "time-only i3bar clock is missing"
grep -Fq 'vm.stats.vm.v_page_count' config/i3/scripts/bar-status || fail "FreeBSD RAM usage source is missing"
grep -Fq 'RAM %s' config/i3/scripts/bar-status || fail "RAM usage block is missing"
grep -Fq 'hw.pagesize' config/i3/scripts/bar-status || fail "RAM total must use the system page size"
grep -Fq '%.1f/%.1fG %d%%' config/i3/scripts/bar-status || fail "RAM used/total GiB and percentage format is missing"
grep -Fq 'set $background #151822' config/i3/config || fail "i3 background must use MinMax graphite"
grep -Fq 'set $border #30384F' config/i3/config || fail "i3 borders must use the subdued MinMax border"
grep -Fq 'set $comment #62677F' config/i3/config || fail "i3 secondary text must use the updated neutral"
grep -Fq 'client.unfocused        $border     $background $comment' config/i3/config || fail "inactive window text must remain readable"
# Window borders and native i3bar use semantic MinMax Phosphor roles.
for role in \
    'set $background #151822' \
    'set $surface #22283A' \
    'set $border #30384F' \
    'set $comment #62677F' \
    'set $disabled #777D99' \
    'set $foreground #C6CAD8' \
    'set $bright #D7E9C3' \
    'set $signature #B8E49B' \
    'set $cyan #83D9D0' \
    'set $amber #F2AD72' \
    'set $red #E58D91'; do
    grep -Fq "$role" config/i3/config || fail "i3 is missing MinMax palette role: $role"
done
grep -Fq 'client.focused          $border_focus $background $bright' config/i3/config || fail "focused window border and text must use MinMax signature/bright roles"
grep -Fq 'client.focused_inactive $border_muted $background $foreground' config/i3/config || fail "inactive focused window must use MinMax border and foreground"
grep -Fq 'client.urgent           $red        $background $bright' config/i3/config || fail "urgent window must use MinMax error colors"
grep -Fq 'font pango:Maple Mono NF 9' config/i3/config || fail "i3bar must retain the Maple Mono font"
grep -Fq 'status_command sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/bar-status"' config/i3/config || fail "native i3bar status generator is missing"
grep -Fq 'focused_workspace $background $signature $background' config/i3/config || fail "focused workspace must use MinMax signature green"
grep -Fq 'inactive_workspace $background $comment $background' config/i3/config || fail "inactive workspace must use muted MinMax text"
sh -n config/i3/scripts/bar-status || fail "i3bar status generator shell syntax"
grep -Fq 'color_good = "#B8E49B"' config/i3/i3status.conf || fail "i3status good state must use MinMax signature green"
grep -Fq 'color_degraded = "#F2AD72"' config/i3/i3status.conf || fail "i3status warning state must use MinMax amber"
grep -Fq 'color_bad = "#E58D91"' config/i3/i3status.conf || fail "i3status error state must use MinMax red"
grep -Fq 'markup = "pango"' config/i3/i3status.conf || fail "i3status must retain Pango markup support"
grep -Fq 'min_width = 12' config/i3/i3status.conf || fail "i3status clock width must remain compact"
! grep -Fq 'min_width = 132' config/i3/i3status.conf || fail "i3status clock width must not reserve 132 characters"
grep -Fq 'background-color: #151822' config/waybar/style.css || fail "Waybar background must match i3bar background"
grep -Fq 'color: #C6CAD8' config/waybar/style.css || fail "Waybar foreground must match i3bar foreground"
grep -Fq 'secondary: #62677F;' config/i3/rofi/minmax-phosphor.rasi || fail "Rofi secondary text must use the updated neutral"
grep -Fq 'group: 12' config/tools/lsd/config/colors.yaml || fail "lsd group labels must use readable spectral blue"
grep -Fq 'older: 7' config/tools/lsd/config/colors.yaml || fail "lsd old-date text must remain readable"
grep -Fq '#62677F' config/tools/bat/config/themes/Minmax-Phosphor.tmTheme || fail "bat invisibles must use the updated neutral"
! grep -Eq '^set \$ws(5|6|7|8|9|10) ' config/i3/config || fail "unexpected extra workspace definition"
grep -Fq 'format = "  %I:%M %p "' config/i3/i3status.conf || fail "i3status must show time only, without a date or icon"
! grep -Eq '%([adb])([^[:alpha:]]|$)|󰥔' config/i3/i3status.conf || fail "i3status must not display a date or clock icon"
grep -Fq 'min_width = 12' config/i3/i3status.conf || fail "i3status clock must have a compact width"
grep -Fq 'locale = "C"' config/i3/i3status.conf || fail "i3 clock must use stable AM/PM locale formatting"
grep -Fq 'align = "right"' config/i3/i3status.conf || fail "i3 clock must remain right-aligned at the end of the status bar"
[[ $(grep -n 'set \$ws1 ' config/i3/config | cut -d: -f1) -lt $(grep -n 'bindsym \$mod+1 workspace' config/i3/config | cut -d: -f1) ]] || fail "workspace variables must precede bindings"
grep -Fq 'scripts/session' config/i3/config || fail "session startup is missing"
grep -Fq 'scripts/audio' config/i3/config || fail "cross-platform audio helper is missing"
grep -Fq 'bindsym $mod+Shift+p exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" power' config/i3/config || fail "session menu must use the shared Rofi toggle controller"
grep -Fq 'exec "$script_dir/power-menu"' config/i3/scripts/rofi-toggle || fail "shared Rofi controller must dispatch to the power menu"
grep -Fq 'bindsym $mod+Shift+m exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" volume' config/i3/config || fail "volume shortcut must dispatch through the shared Rofi toggle controller"
grep -Fq 'volume)' config/i3/scripts/rofi-toggle || fail "shared Rofi controller must expose volume dispatch"
grep -Fq 'exec "$script_dir/volume-menu"' config/i3/scripts/rofi-toggle || fail "shared Rofi controller must launch the volume menu script"
grep -Fq 'bindsym $mod+Shift+p exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" power' config/i3/config || fail "session menu must use the shared Rofi toggle controller"
grep -Fq 'bindsym $mod+Tab exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" window' config/i3/config || fail "window switcher must use Super+Tab"
grep -Fq 'bindsym $mod+Ctrl+Tab workspace back_and_forth' config/i3/config || fail "previous-workspace shortcut must move off Super+Tab"
grep -Fq 'dunstctl history-pop' config/i3/config || fail "notification history shortcut is missing"
grep -Fq 'animations = (' config/i3/picom-balanced.conf || fail "Picom animations are missing"
grep -Fq 'preset = "appear"' config/i3/picom-balanced.conf || fail "window open animation is missing"
grep -Fq 'backend = "xrender"' config/i3/picom-compat.conf || fail "XRender fallback is missing"
grep -Fq 'compositor" set compat' config/i3/config || fail "compatibility profile shortcut is missing"
grep -Fq 'backend = "glx"' config/i3/picom-performance.conf || fail "GLX performance profile is missing"
grep -Fq 'mixer vol=+5%' config/i3/scripts/audio || fail "FreeBSD mixer volume support is missing"
grep -Fq 'mixer vol.mute=toggle' config/i3/scripts/audio || fail "FreeBSD mixer mute support is missing"
grep -Fq 'Toggle microphone mute' config/i3/scripts/volume-menu || fail "volume menu must expose microphone mute"
grep -Fq 'Open graphical mixer' config/i3/scripts/volume-menu || fail "volume menu must expose the optional graphical mixer"
pass "i3 feature configuration"

if command -v i3 >/dev/null 2>&1; then
    i3 -C -c "$ROOT/config/i3/config" || fail "i3 config parser"
    pass "i3 config parser"

if command -v i3status >/dev/null 2>&1; then
    i3status --config config/i3/i3status.conf --run-once >/dev/null 2>&1 || fail "i3status configuration parser"
    pass "i3status configuration parser"
fi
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

# Wallpaper persistence follows XDG_STATE_HOME and stores a restorable absolute path.
wallpaper_tmp="$(mktemp -d)"
trap 'rm -rf "$tmp" "$wallpaper_tmp"' EXIT
mkdir -p "$wallpaper_tmp/bin" "$wallpaper_tmp/home/Pictures"
cat > "$wallpaper_tmp/bin/feh" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod +x "$wallpaper_tmp/bin/feh"
: > "$wallpaper_tmp/home/Pictures/test.png"
HOME="$wallpaper_tmp/home" XDG_STATE_HOME="$wallpaper_tmp/state" PATH="$wallpaper_tmp/bin:$PATH" \
    sh config/i3/scripts/wallpaper set "$wallpaper_tmp/home/Pictures/test.png" || fail "wallpaper state write"
[[ -f "$wallpaper_tmp/state/i3/wallpaper" ]] || fail "wallpaper must persist under XDG_STATE_HOME"
[[ ! -e "$wallpaper_tmp/home/.local/state/i3/wallpaper" ]] || fail "wallpaper must not bypass XDG_STATE_HOME"
HOME="$wallpaper_tmp/home" XDG_STATE_HOME=relative PATH="$wallpaper_tmp/bin:$PATH" \
    sh config/i3/scripts/wallpaper set "$wallpaper_tmp/home/Pictures/test.png" || fail "relative XDG_STATE_HOME fallback"
[[ -f "$wallpaper_tmp/home/.local/state/i3/wallpaper" ]] || fail "relative XDG_STATE_HOME must use the standard state path"

# Display selection must prefer the primary output and never force a machine-specific mode.
cat > "$wallpaper_tmp/bin/xrandr" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$XRANDR_LOG"
if [ "$1" = "--query" ]; then
    cat <<'OUT'
HDMI-A-0 connected 1366x768+0+0
   1366x768 75.00*+
DP-1 connected primary 1920x1080+1366+0
   1920x1080 60.00*+
OUT
fi
EOF
chmod +x "$wallpaper_tmp/bin/xrandr"
XRANDR_LOG="$wallpaper_tmp/xrandr.log" HOME="$wallpaper_tmp/home" PATH="$wallpaper_tmp/bin:$PATH" \
    sh config/i3/scripts/display
grep -Fq -- '--output DP-1 --auto' "$wallpaper_tmp/xrandr.log" || fail "display helper must prefer primary output and its preferred mode"
! grep -Fq -- '--output HDMI-A-0 --mode 1366x768' "$wallpaper_tmp/xrandr.log" || fail "display helper must not force the old machine-specific mode"
pass "XDG wallpaper persistence and portable display selection"

# A relative XDG_STATE_HOME must fall back instead of writing into the working directory.
mkdir -p "$wallpaper_tmp/home/.local/state/i3"
printf 'compat\n' > "$wallpaper_tmp/home/.local/state/i3/picom-profile"
profile="$(HOME="$wallpaper_tmp/home" XDG_STATE_HOME=relative sh config/i3/scripts/compositor status)"
[[ "$profile" == "compat" ]] || fail "compositor must normalize relative XDG_STATE_HOME"
pass "compositor XDG state normalization"

mkdir -p "$wallpaper_tmp/custom-state/i3"
printf 'performance\n' > "$wallpaper_tmp/custom-state/i3/picom-profile"
profile="$(HOME="$wallpaper_tmp/home" XDG_STATE_HOME="$wallpaper_tmp/custom-state" sh config/i3/scripts/compositor status)"
[[ "$profile" == "performance" ]] || fail "compositor must honor absolute XDG_STATE_HOME"

XRANDR_LOG="$wallpaper_tmp/xrandr-override.log" MINMAX_DISPLAY_MODE=1920x1080 MINMAX_DISPLAY_RATE=60 \
    HOME="$wallpaper_tmp/home" PATH="$wallpaper_tmp/bin:$PATH" sh config/i3/scripts/display
grep -Fq -- '--output DP-1 --mode 1920x1080 --rate 60' "$wallpaper_tmp/xrandr-override.log" || fail "display helper must honor supported explicit mode overrides"
grep -Fq 'case "$config_home" in /*)' config/i3/scripts/session || fail "session must normalize relative XDG_CONFIG_HOME"
grep -Fq 'case "$config_home" in /*)' config/i3/scripts/power-menu || fail "power menu must normalize relative XDG_CONFIG_HOME"
pass "absolute XDG state and explicit display-mode overrides"
