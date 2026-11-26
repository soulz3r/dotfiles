#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
mkdir -p "$mock_bin"

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$@" >"$HYPRCTL_ARGS"
MOCK
chmod +x "$mock_bin"

PATH="$mock_bin:$PATH" \
HYPRCTL_ARGS="$temporary_dir/args" \
    bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.example.App

mapfile -t args <"$temporary_dir/args"
[[ "${args[0]}" == "dispatch" ]]
[[ "${args[1]}" == "exec" ]]
[[ "${args[2]}" == "[float; size 900 600; center; dimaround] gtk-launch org.example.App" ]]

grep -Fq 'map shift+enter launch --type=background bash -lc 'exec bash "$HOME/.config/launcher/integrations/hyprland/select-popup.sh"'' "$LAUNCHER_HOME/kitty.conf"
grep -Fq 'popup_marker="$runtime_dir/popup-next"' "$LAUNCHER_HOME/bin/launcher"
grep -Fq '[[ -e "$popup_marker" ]]' "$LAUNCHER_HOME/bin/launcher"
grep -Fq 'open-popup.sh' "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh"

printf 'PASS popup launch uses centered, dimmed 900x600 Hyprland exec rules\n'
printf 'PASS Shift+Enter marks and submits the next fzf selection\n'
