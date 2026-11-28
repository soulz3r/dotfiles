#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin"
export PATH="$tmp/bin:$PATH" CLIENTS="$tmp/clients.json" ACTIONS="$tmp/actions"
printf '[]\n' >"$CLIENTS"
: >"$ACTIONS"

cat >"$tmp/bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
  -j)
    case "$2" in
      clients) cat "$CLIENTS" ;;
      *) exit 2 ;;
    esac ;;
  dispatch)
    printf '%s\n' "$2" >>"$ACTIONS"
    if [[ "$2" == *"hl.dsp.exec_cmd("* ]]; then
      printf '[{"address":"0xpopup"}]\n' >"$CLIENTS"
    fi
    ;;
  *) exit 2 ;;
esac
MOCK
chmod +x "$tmp/bin/hyprctl"

# Floating geometry is applied to the actual mapped client address.
bash "$LAUNCHER_HOME/integrations/hyprland/open-popup.sh" kitty --title TestApp true
grep -Fq 'hl.dsp.exec_cmd([[kitty --title TestApp true]], { float = true, size = { 900, 600 }, center = true, dim_around = true })' "$ACTIONS"
grep -Fq 'resizewindowpixel exact 900 600,address:0xpopup' "$ACTIONS"
grep -Fq "hl.dsp.focus({ window = 'address:0xpopup' })" "$ACTIONS"
printf 'PASS floating popup geometry is applied by mapped client address\n'

# Toggleable custom apps are moved into their unique special workspace.
: >"$ACTIONS"
printf '[]\n' >"$CLIENTS"
POPUP_WORKSPACE=szlauncher-test POPUP_FLOAT=false \
  bash "$LAUNCHER_HOME/integrations/hyprland/open-popup.sh" firefox --new-window
! grep -Fq 'float = true' "$ACTIONS"
grep -Fq 'movetoworkspace special:szlauncher-test,address:0xpopup' "$ACTIONS"
grep -Fq "hl.dsp.focus({ window = 'address:0xpopup' })" "$ACTIONS"
printf 'PASS normal toggleable windows move into a dedicated special workspace\n'
