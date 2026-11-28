#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/runtime" "$tmp/home/.config/kitty" "$tmp/data/boxtube/.venv/bin"
export HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/runtime" XDG_DATA_HOME="$tmp/data"
export PATH="$tmp/bin:$PATH" CLIENTS="$tmp/clients.json" ACTIONS="$tmp/actions" LAUNCHES="$tmp/launches" FOCUSED="$tmp/focused-window"
export LAUNCHER_APPS_CONFIG="$LAUNCHER_HOME/config/apps.json"
export LAUNCHER_OPEN_POPUP="$tmp/open-popup"
printf '#!/usr/bin/env bash\nexit 0\n' >"$tmp/data/boxtube/.venv/bin/boxtube"
chmod +x "$tmp/data/boxtube/.venv/bin/boxtube"
printf '[]\n' >"$CLIENTS"
: >"$ACTIONS"
: >"$LAUNCHES"

cat >"$tmp/bin/herdr" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat >"$tmp/bin/firefox" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat >"$tmp/bin/kitty" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat >"$tmp/bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
  -j)
    case "$2" in
      monitors) printf '[{"focused":true,"width":1920,"height":1080,"scale":1,"transform":0}]\n' ;;
      clients) cat "$CLIENTS" ;;
      *) exit 2 ;;
    esac ;;
  dispatch)
    printf '%s %s\n' "$2" "${3:-}" >>"$ACTIONS"
    if [[ "$2" == hl.dsp.exec_cmd* ]]; then
      printf '[{"address":"0xspawned","class":"szlauncher-yazi","initialClass":"szlauncher-yazi","workspace":{"name":"1"}}]\n' >"$CLIENTS"
    elif [[ "$2" == hl.dsp.focus* ]]; then
      address="$(sed -n "s/.*address:\\([^']*\\).*/\\1/p" <<<"$2")"
      printf '%s\n' "$address" >"$FOCUSED"
    elif [[ "$2" == hl.dsp.window.move* ]]; then
      workspace="$(sed -n "s/.*workspace = 'special:\\([^']*\\)'.*/special:\\1/p" <<<"$2")"
      address="$(cat "$FOCUSED")"
      jq --arg ws "$workspace" --arg address "$address" \
        'map(if .address == $address then .workspace.name = $ws else . end)' \
        "$CLIENTS" >"$CLIENTS.tmp"
      mv "$CLIENTS.tmp" "$CLIENTS"
    fi
    ;;
  *) exit 2 ;;
esac
MOCK
cat >"$tmp/bin/kitten" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$ACTIONS"
if [[ "$*" == *" ls" ]]; then
  exit 0
fi
if [[ "$*" == *"resize-os-window --action=show"* ]]; then
  printf '[{"address":"0xlegacy","class":"kitty","initialClass":"launcher-yazi","workspace":{"name":"1"}}]\n' >"$CLIENTS"
  exit 0
fi
exit 2
MOCK
cat >"$tmp/open-popup" <<'MOCK'
#!/usr/bin/env bash
printf 'float=%s width=%s height=%s workspace=%s command=' "$POPUP_FLOAT" "$POPUP_WIDTH" "$POPUP_HEIGHT" "${POPUP_WORKSPACE:-}" >>"$LAUNCHES"
printf '<%s>' "$@" >>"$LAUNCHES"
printf '\n' >>"$LAUNCHES"
if [[ -n "${POPUP_WORKSPACE:-}" ]]; then
  printf '[{"address":"0xapp","class":"szlauncher-yazi","initialClass":"szlauncher-yazi","workspace":{"name":"special:%s"}}]\n' "$POPUP_WORKSPACE" >"$CLIENTS"
else
  printf '[{"address":"0xapp","workspace":{"name":"1"}}]\n' >"$CLIENTS"
fi
MOCK
chmod +x "$tmp/bin/herdr" "$tmp/bin/firefox" "$tmp/bin/kitty" "$tmp/bin/kitten" "$tmp/bin/hyprctl" "$tmp/open-popup"

appctl="$LAUNCHER_HOME/bin/appctl"

bash "$appctl" validate
bindings="$(bash "$appctl" bindings)"
grep -Fq $'herdr\tSUPER + A\tHerdr' <<<"$bindings"
grep -Fq $'yazi\tSUPER + E\tYazi' <<<"$bindings"
list="$(bash "$appctl" list)"
grep -Fq $'Yazi [custom]\t@custom:yazi' <<<"$list"
printf 'PASS configuration validation and registry exports\n'

bash "$appctl" toggle yazi
grep -Fq 'float=true width=900 height=600 workspace=szlauncher-yazi' "$LAUNCHES"
grep -Fq "<$LAUNCHER_HOME/bin/explorer><$HOME>" "$LAUNCHES"
[[ "$(wc -l <"$LAUNCHES")" -eq 1 ]]
printf 'PASS first toggle launches a configured terminal app into its special workspace\n'

bash "$appctl" toggle yazi
grep -Fq "hl.dsp.workspace.toggle_special('szlauncher-yazi')" "$ACTIONS"
[[ "$(wc -l <"$LAUNCHES")" -eq 1 ]]
printf 'PASS subsequent toggle changes workspace visibility without relaunching\n'

printf '[]\n' >"$CLIENTS"
bash "$appctl" toggle yazi
[[ "$(wc -l <"$LAUNCHES")" -eq 2 ]]
printf 'PASS closed applications are detected and relaunched\n'

# Adopt an existing window left on a normal workspace by the broken Lua
# dispatcher calls. It must not spawn another process.
printf '[{"address":"0xstranded","class":"szlauncher-yazi","initialClass":"szlauncher-yazi","workspace":{"name":"2"}}]\n' >"$CLIENTS"
before="$(wc -l <"$LAUNCHES")"
bash "$appctl" toggle yazi
after="$(wc -l <"$LAUNCHES")"
[[ "$after" -eq "$before" ]]
jq -e '.[] | select(.address == "0xstranded" and .workspace.name == "special:szlauncher-yazi")' "$CLIENTS" >/dev/null
grep -Fq "hl.dsp.window.move({ workspace = 'special:szlauncher-yazi', follow = true })" "$ACTIONS"
bash "$appctl" toggle yazi
grep -Fq "hl.dsp.workspace.toggle_special('szlauncher-yazi')" "$ACTIONS"
printf 'PASS stranded launcher windows are adopted and toggled without relaunching\n'

# Exercise the real popup launcher. Its exec_cmd creates a normal-workspace
# window, then the Lua window.move dispatcher must adopt and show it.
printf '[]\n' >"$CLIENTS"
export LAUNCHER_OPEN_POPUP="$LAUNCHER_HOME/integrations/hyprland/open-popup.sh"
bash "$appctl" toggle yazi
jq -e '.[] | select(.address == "0xspawned" and .workspace.name == "special:szlauncher-yazi")' "$CLIENTS" >/dev/null
grep -Fq "hl.dsp.window.move({ workspace = 'special:szlauncher-yazi', follow = true })" "$ACTIONS"
export LAUNCHER_OPEN_POPUP="$tmp/open-popup"
printf 'PASS real popup launcher moves and shows the spawned window through Lua dispatch\n'

bash "$appctl" toggle herdr
grep -Fq 'float=true width=1920 height=1080 workspace=szlauncher-herdr' "$LAUNCHES"
printf 'PASS percentage geometry resolves against the focused monitor\n'

bash "$appctl" toggle boxtube
grep -Fq "<$XDG_DATA_HOME/boxtube/.venv/bin/boxtube>" "$LAUNCHES"
printf 'PASS supported environment placeholders resolve in argv elements\n'

# Adopt an old hidden Kitty popup once, preserving its running process.
printf '[]\n' >"$CLIENTS"
mkdir -p "$XDG_RUNTIME_DIR/launcher"
python3 - "$XDG_RUNTIME_DIR/launcher/yazi.sock" <<'PYTHON'
import socket
import sys
sock = socket.socket(socket.AF_UNIX)
sock.bind(sys.argv[1])
sock.close()
PYTHON
before="$(wc -l <"$LAUNCHES")"
bash "$appctl" toggle yazi
after="$(wc -l <"$LAUNCHES")"
[[ "$after" -eq "$before" ]]
grep -Fq 'resize-os-window --action=show' "$ACTIONS"
grep -Fq "hl.dsp.window.move({ workspace = 'special:szlauncher-yazi', follow = true })" "$ACTIONS"
bash "$appctl" toggle yazi
grep -Fq "hl.dsp.workspace.toggle_special('szlauncher-yazi')" "$ACTIONS"
printf 'PASS legacy hidden Kitty windows migrate without restarting their process\n'

# Non-toggleable normal windows launch on every invocation and are not moved
# into a managed special workspace.
jq '.applications.firefox = {name:"Firefox",key:"SUPER + F",command:["firefox","--new-window"],terminal:false,toggleable:false,window:{type:"normal"}} | .applications.scratch = {name:"Scratch",command:["firefox"],terminal:false,toggleable:true,window:{type:"normal"}}' \
  "$LAUNCHER_HOME/config/apps.json" >"$tmp/apps-with-firefox.json"
export LAUNCHER_APPS_CONFIG="$tmp/apps-with-firefox.json"
before="$(wc -l <"$LAUNCHES")"
bash "$appctl" toggle firefox
bash "$appctl" toggle firefox
after="$(wc -l <"$LAUNCHES")"
[[ "$after" -eq $((before + 2)) ]]
grep -Fq 'float=false width=0 height=0 workspace=' "$LAUNCHES"
grep -Fq '<firefox><--new-window>' "$LAUNCHES"
printf 'PASS non-toggleable normal applications launch normally on every invocation\n'

bash "$appctl" toggle scratch
grep -Fq 'float=false width=0 height=0 workspace=szlauncher-scratch' "$LAUNCHES"
bash "$appctl" toggle scratch
grep -Fq "hl.dsp.workspace.toggle_special('szlauncher-scratch')" "$ACTIONS"
printf 'PASS toggleable normal windows use the same process-preserving workspace lifecycle\n'

jq '.applications.firefox.key = "SUPER + A"' "$tmp/apps-with-firefox.json" >"$tmp/invalid-apps.json"
if LAUNCHER_APPS_CONFIG="$tmp/invalid-apps.json" bash "$appctl" validate >/dev/null 2>&1; then
  printf 'Duplicate keybinding was accepted.\n' >&2
  exit 1
fi
printf 'PASS invalid and conflicting configuration is rejected\n'
