#!/usr/bin/env bash
set -euo pipefail
TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/data/applications" "$tmp/home"
export PATH="$tmp/bin:$PATH" HOME="$tmp/home" XDG_DATA_HOME="$tmp/data" XDG_DATA_DIRS="$tmp/system"
export CALLS="$tmp/calls"
: >"$CALLS"
cat >"$tmp/data/applications/terminal-app.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Terminal App
Terminal=true
Exec=demo-cli --flag "two words" %U
DESKTOP
cat >"$tmp/data/applications/gui-app.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=GUI App
Terminal=false
Exec=demo-gui
DESKTOP
cat >"$tmp/bin/kitty" <<'MOCK'
#!/usr/bin/env bash
printf 'kitty' >>"$CALLS"; printf ' <%s>' "$@" >>"$CALLS"; printf '\n' >>"$CALLS"
MOCK
cat >"$tmp/bin/gtk-launch" <<'MOCK'
#!/usr/bin/env bash
printf 'gtk-launch' >>"$CALLS"; printf ' <%s>' "$@" >>"$CALLS"; printf '\n' >>"$CALLS"
MOCK
cat >"$tmp/open-popup" <<'MOCK'
#!/usr/bin/env bash
printf 'popup' >>"$CALLS"; printf ' <%s>' "$@" >>"$CALLS"; printf '\n' >>"$CALLS"
MOCK
cat >"$tmp/open-app-popup" <<'MOCK'
#!/usr/bin/env bash
printf 'gui-popup' >>"$CALLS"; printf ' <%s>' "$@" >>"$CALLS"; printf '\n' >>"$CALLS"
MOCK
chmod +x "$tmp/bin/kitty" "$tmp/bin/gtk-launch" "$tmp/open-popup" "$tmp/open-app-popup"
export LAUNCHER_OPEN_POPUP="$tmp/open-popup" LAUNCHER_OPEN_APP_POPUP="$tmp/open-app-popup"
python3 "$LAUNCHER_HOME/bin/desktop-launch.py" normal terminal-app
grep -Fq 'kitty <--title=Terminal App> <--class=launcher-desktop-terminal-app> <--> <demo-cli> <--flag> <two words>' "$CALLS"
python3 "$LAUNCHER_HOME/bin/desktop-launch.py" popup terminal-app
grep -Fq 'popup <kitty> <--title=Terminal App> <--class=launcher-desktop-terminal-app> <--> <demo-cli> <--flag> <two words>' "$CALLS"
python3 "$LAUNCHER_HOME/bin/desktop-launch.py" normal gui-app
grep -Fq 'gtk-launch <gui-app>' "$CALLS"
python3 "$LAUNCHER_HOME/bin/desktop-launch.py" popup gui-app
grep -Fq 'gui-popup <gui-app>' "$CALLS"
printf 'PASS desktop entries route dynamically to Kitty or GUI launchers in both modes\n'
