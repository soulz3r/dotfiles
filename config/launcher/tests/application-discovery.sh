#!/usr/bin/env bash
set -euo pipefail
TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT
data_home="$temporary_dir/data"
data_system="$temporary_dir/system"
mkdir -p "$data_home/applications" "$data_system/applications"
cat >"$data_home/applications/editor.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=User Editor
Exec=not-used
DESKTOP
cat >"$data_system/applications/editor.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=System Editor
Exec=not-used
DESKTOP
cat >"$data_home/applications/hidden.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Hidden Override
Hidden=true
DESKTOP
cat >"$data_system/applications/hidden.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Must Not Appear
DESKTOP
cat >"$data_system/applications/terminal.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Terminal App
Terminal=true
DESKTOP
cat >"$data_system/applications/not-show.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Not GNOME Only
NotShowIn=GNOME;
DESKTOP
cat >"$data_system/applications/no-display.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=No Display
NoDisplay=true
DESKTOP
cat >"$data_system/applications/not-app.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Link
Name=Not an Application
DESKTOP
cat >"$data_system/applications/desktop-only.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Hyprland Only
OnlyShowIn=Hyprland;
DESKTOP
cat >"$data_system/applications/gnome-only.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=GNOME Only
OnlyShowIn=GNOME;
DESKTOP
actual="$(HOME="$temporary_dir" XDG_DATA_HOME="$data_home" XDG_DATA_DIRS="$data_system" XDG_CURRENT_DESKTOP=Hyprland:GNOME bash "$LAUNCHER_HOME/lib/applications.sh")"
expected="$(printf 'GNOME Only\tgnome-only\nHyprland Only\tdesktop-only\nTerminal App\tterminal\nUser Editor\teditor')"
[[ "$actual" == "$expected" ]] || {
    printf 'Discovery test failed.\nExpected:\n%s\nActual:\n%s\n' "$expected" "$actual" >&2
    exit 1
}
printf 'PASS application discovery and XDG precedence\n'
