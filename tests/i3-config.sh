#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

config="config/i3/config"

grep -Fq 'exec_always --no-startup-id xset r rate 150 75' "$config" || {
    printf 'FAIL i3 keyboard repeat rate startup command is missing\n' >&2
    exit 1
}

# Keep the four named workspaces and the themed native i3bar.
for workspace in 'set $ws1 "1: MAIN"' 'set $ws2 "2: WEB"' \
    'set $ws3 "3: MUSIC"' 'set $ws4 "4: SOCIAL"'; do
    grep -Fq "$workspace" "$config" || fail "missing named workspace: $workspace"
done
for number in {5..10}; do
    ! grep -Fq "set \$ws$number " "$config" || fail "unexpected extra workspace $number"
done
grep -Fq 'assign [class="(?i)firefox"] $ws2' "$config" || fail 'Firefox WEB assignment is missing'
! grep -Eiq 'spotify|discord|vesktop' "$config" || fail 'unconfirmed app assignments must not be present'
! grep -Fq '󰃭' config/i3/scripts/bar-status || fail 'date icon must not appear in the bar'
! grep -Fq '%a %d %b' config/i3/scripts/bar-status || fail 'date must not appear in the bar'
grep -Fq '%I:%M %p' config/i3/scripts/bar-status || fail 'time-only bar clock is missing'
grep -Fq 'vm.stats.vm.v_page_count' config/i3/scripts/bar-status || fail 'FreeBSD RAM usage source is missing'
grep -Fq 'RAM %s' config/i3/scripts/bar-status || fail 'RAM usage block is missing'
grep -Fq 'hw.pagesize' config/i3/scripts/bar-status || fail 'RAM total must use the system page size'
grep -Fq '%.1f/%.1fG %d%%' config/i3/scripts/bar-status || fail 'RAM used/total GiB and percentage format is missing'
grep -Fq 'font pango:Maple Mono NF 9' "$config" || {
    printf 'FAIL i3bar must retain the Maple Mono font\n' >&2
    exit 1
}
grep -Fq 'status_command sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/bar-status"' "$config" || fail 'i3bar status generator is missing'
grep -Fq 'focused_workspace $background $signature $background' "$config" || fail 'i3bar focused workspace must use MinMax signature green'
grep -Fq 'inactive_workspace $background $comment $background' "$config" || fail 'i3bar inactive workspace must use muted MinMax text'
sh -n config/i3/scripts/bar-status || fail 'i3bar status generator shell syntax'
sh -n config/i3/xinitrc || { printf 'FAIL Xinit startup script syntax\n' >&2; exit 1; }
[[ -f "$config" ]] || { printf 'FAIL missing i3 config\n' >&2; exit 1; }

# Every workspace variable must be defined before the first binding/assignment
# that expands it. i3 config variables are parsed in file order.
python3 - "$config" <<'PY'
import re
import sys
from pathlib import Path

lines = Path(sys.argv[1]).read_text().splitlines()
defined = set()
for number, line in enumerate(lines, 1):
    match = re.match(r"\s*set\s+(\$\w+)\s+", line)
    if match:
        defined.add(match.group(1))
    if re.match(r"\s*(bindsym|assign|for_window)\b", line):
        for variable in re.findall(r"\$ws\d+", line):
            if variable not in defined:
                raise SystemExit(f"FAIL {variable} is used before definition at {number}")
PY

while IFS= read -r script; do
    [[ -f "config/i3/scripts/$script" ]] || {
        printf 'FAIL i3 references missing helper: %s\n' "$script" >&2
        exit 1
    }
    sh -n "config/i3/scripts/$script" || {
        printf 'FAIL shell syntax in i3 helper: %s\n' "$script" >&2
        exit 1
    }
done < <(grep -oE 'scripts/[A-Za-z0-9._-]+' "$config" | sort -u | sed 's|^scripts/||')

while IFS= read -r script; do
    sh -n "$script" || {
        printf 'FAIL shell syntax: %s\n' "$script" >&2
        exit 1
    }
done < <(find config/i3/scripts -type f -print)

if command -v i3 >/dev/null 2>&1; then
    i3 -C -c "$ROOT/$config" || {
        printf 'FAIL i3 parser rejected %s\n' "$config" >&2
        exit 1
    }
    printf 'PASS i3 parser validation\n'
else
    printf 'SKIP i3 parser validation (i3 is not installed)\n'
fi

printf 'PASS i3 workspace ordering and helper references\n'

# Rofi launcher must retain the adapted adi1090x type-1/style-3 structure
# and use the canonical MinMax Phosphor palette.
rofi_theme="config/i3/rofi/minmax-phosphor.rasi"
rofi_config="config/i3/rofi/config.rasi"
[[ -f "$rofi_theme" && -f "$rofi_config" ]] || {
    printf 'FAIL Rofi theme or configuration is missing\n' >&2
    exit 1
}
for value in 'width: 460px' 'lines: 6' 'children: [ inputbar, message, listview, mode-switcher ]' \
    'background: #151822F2' 'surface: #22283A' 'selection: #3A4057' \
    'foreground: #C6CAD8' 'bright: #D7E9C3' 'green: #B8E49B' \
    'cyan: #83D9D0' 'violet: #BDA7F2' 'amber: #F2AD72'; do
    grep -Fq "$value" "$rofi_theme" || {
        printf 'FAIL Rofi MinMax style is missing: %s\n' "$value" >&2
        exit 1
    }
done
for binding in \
    'bindsym F13 exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" drun' \
    'bindsym $mod+Shift+d exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" run' \
    'bindsym $mod+Tab exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" window' \
    'bindsym $mod+Shift+p exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" power' \
    'bindsym $mod+Shift+m exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" volume'; do
    grep -Fq "$binding" "$config" || fail "Rofi shortcut must use the shared toggle controller: $binding"
done
grep -Fq 'kb-cancel: "Escape,F13";' "$rofi_config" || fail 'Rofi must close on a standalone Super tap'
grep -Fq 'keycode 248 = F13' config/i3/Xmodmap || fail 'reserved F13 keycode mapping is missing'
! grep -Eq '^#' config/i3/Xmodmap || fail 'Xmodmap files must use ! rather than # for comments'
grep -Eq '^!' config/i3/Xmodmap || fail 'Xmodmap comments must use the Xmodmap comment character'
grep -Fq 'xmodmap "$config_dir/Xmodmap"' config/i3/scripts/session || fail 'session must load the persistent Xmodmap file'
map_line=$(grep -nF 'xmodmap "$config_dir/Xmodmap"' config/i3/scripts/session | cut -d: -f1)
xcape_line=$(grep -nF 'start_once xcape xcape -e "Super_L=F13;Super_R=F13"' config/i3/scripts/session | cut -d: -f1)
[[ "$map_line" -lt "$xcape_line" ]] || fail 'Xmodmap must load before xcape starts'
grep -Fq 'start_once xcape xcape -e "Super_L=F13;Super_R=F13"' config/i3/scripts/session || fail 'standalone Super key handler is missing'
grep -Fq 'xcape' packages/freebsd/desktop-i3.txt || fail 'FreeBSD i3 profile must install xcape'
grep -Fxq 'xmodmap' packages/freebsd/desktop-i3.txt || fail 'FreeBSD i3 profile must install xmodmap'
grep -Fq 'xcape' packages/arch/desktop-i3.txt || fail 'Arch i3 profile must install xcape'
grep -Fxq 'xorg-xmodmap' packages/arch/desktop-i3.txt || fail 'Arch i3 profile must install xorg-xmodmap'
! grep -Fq 'bindsym $mod+d ' "$config" || fail 'application launcher must use a standalone Super tap, not Super+D'
grep -Fq 'pgrep -x rofi' config/i3/scripts/rofi-toggle || fail 'shared Rofi controller must detect an open menu'
grep -Fq 'pkill -x rofi' config/i3/scripts/rofi-toggle || fail 'shared Rofi controller must close an open menu'
sh -n config/i3/scripts/rofi-toggle || fail 'shared Rofi controller shell syntax'
grep -Fq 'bindsym $mod+Shift+m exec --no-startup-id sh "${XDG_CONFIG_HOME:-$HOME/.config}/i3/scripts/rofi-toggle" volume' "$config" || fail 'Rofi volume shortcut must use the shared toggle controller'
grep -Fq 'exec "$script_dir/volume-menu"' config/i3/scripts/rofi-toggle || fail 'shared Rofi controller must dispatch to the volume menu'
grep -Fq 'bindsym $mod+Ctrl+Tab workspace back_and_forth' "$config" || {
    printf 'FAIL previous-workspace shortcut must not collide with the window switcher\n' >&2
    exit 1
}
grep -Fq 'modi: "drun,run,window"' "$rofi_config" || {
    printf 'FAIL Rofi must expose drun, run, and window modes\n' >&2
    exit 1
}
grep -Fq 'show-icons: false' "$rofi_config" || {
    printf 'FAIL Rofi style-3 compact text layout changed\n' >&2
    exit 1
}
grep -Fq 'kb-mode-next: "Control+Tab,Shift+Right"' "$rofi_config" || {
    printf 'FAIL Rofi next-mode toggle is missing\n' >&2
    exit 1
}
grep -Fq 'kb-mode-previous: "Control+Shift+Tab,Shift+Left"' "$rofi_config" || {
    printf 'FAIL Rofi previous-mode toggle is missing\n' >&2
    exit 1
}
if command -v rofi >/dev/null 2>&1; then
    rofi -no-config -rasi-validate "$rofi_theme" || {
        printf 'FAIL Rofi rejected the MinMax theme\n' >&2
        exit 1
    }
    rofi -no-config -rasi-validate "$rofi_config" || {
        printf 'FAIL Rofi rejected its base configuration\n' >&2
        exit 1
    }
    printf 'PASS Rofi theme parser validation\n'
else
    printf 'SKIP Rofi parser validation (rofi is not installed)\n'
fi
