#!/usr/bin/env bash
set -euo pipefail
TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/runtime" "$tmp/home/.config/kitty" "$tmp/data/boxtube/.venv/bin"
export HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/runtime" XDG_DATA_HOME="$tmp/data"
export PATH="$tmp/bin:$PATH" ACTIONS="$tmp/actions" LAUNCHED="$tmp/launched" SOCKET="$tmp/runtime/launcher/yazi.sock"
: >"$tmp/data/boxtube/.venv/bin/boxtube"; chmod +x "$tmp/data/boxtube/.venv/bin/boxtube"

cat >"$tmp/bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
  -j)
    case "$2" in
      clients)
        if [[ -e "$LAUNCHED" ]]; then printf '[{"address":"0xpopup","class":"kitty","initialClass":"launcher-yazi","initialTitle":"Yazi","mapped":true}]\n'; else printf '[]\n'; fi ;;
      monitors) printf '[{"id":0,"name":"DP-1","focused":true,"x":0,"y":0,"width":1920,"height":1080,"scale":1,"transform":0}]\n' ;;
      *) exit 2 ;;
    esac ;;
  dispatch)
    printf '%s\n' "$2" >>"$ACTIONS"
    if [[ "$2" == *'hl.dsp.exec_cmd('* ]]; then : >"$LAUNCHED"; mkdir -p "$(dirname "$SOCKET")"; : >"$SOCKET"; fi ;;
  *) exit 2 ;;
esac
MOCK
cat >"$tmp/bin/kitty" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat >"$tmp/bin/kitten" <<'MOCK'
#!/usr/bin/env bash
if [[ "$*" == *' ls' ]]; then [[ -e "$SOCKET" ]]; exit $?; fi
printf '%s\n' "$*" >>"$ACTIONS"
MOCK
chmod +x "$tmp/bin/"*

jq '.apps.yazi.geometry={mode:"percent",width:75,height:80,position:"center",x:0,y:0}' \
  "$LAUNCHER_HOME/config/popups.json" >"$tmp/popups.json"
export LAUNCHER_POPUPS_CONFIG="$tmp/popups.json"
: >"$ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-yazi"
grep -Fq -- 'size = { 1440, 864 }' "$ACTIONS"
grep -Fq -- 'resizewindowpixel exact 1440 864,address:0xpopup' "$ACTIONS"
grep -Fq -- 'movewindowpixel exact 240 108,address:0xpopup' "$ACTIONS"
[[ "$(cat "$XDG_RUNTIME_DIR/launcher/yazi.visible")" == 1 ]]
printf 'PASS configurable percentage geometry is calculated from the active monitor\n'

: >"$ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-yazi"
grep -Fq -- 'resize-os-window --action=hide' "$ACTIONS"
[[ "$(cat "$XDG_RUNTIME_DIR/launcher/yazi.visible")" == 0 ]]
: >"$ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-yazi"
grep -Fq -- 'resize-os-window --action=show' "$ACTIONS"
grep -Fq -- 'resizewindowpixel exact 1440 864,address:0xpopup' "$ACTIONS"
[[ "$(cat "$XDG_RUNTIME_DIR/launcher/yazi.visible")" == 1 ]]
[[ "$(grep -c "hl.dsp.exec_cmd" "$ACTIONS" || true)" == 0 ]]
printf 'PASS repeated toggles preserve the process and restore the configured geometry\n'
