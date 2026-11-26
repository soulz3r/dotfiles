#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
mkdir -p "$mock_bin" "$temporary_dir/runtime"
export XDG_RUNTIME_DIR="$temporary_dir/runtime"

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
    -j)
        if [[ -e "$HYPRCTL_LAUNCHED" ]]; then
            printf '[{"address":"0xpopup"}]\n'
        else
            printf '[]\n'
        fi
        ;;
    dispatch)
        printf '%s\n' "$2" >>"$HYPRCTL_ACTIONS"
        if [[ "$2" == *"hl.dsp.exec_cmd("* ]]; then
            : >"$HYPRCTL_LAUNCHED"
        fi
        ;;
    *)
        printf 'Unexpected hyprctl arguments: %s\n' "$*" >&2
        exit 2
        ;;
esac
MOCK

cat >"$mock_bin/nautilus" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/zen-bin" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

chmod +x "$mock_bin/"*

export PATH="$mock_bin:$PATH"
export HYPRCTL_ACTIONS="$temporary_dir/actions"
export HYPRCTL_LAUNCHED="$temporary_dir/launched"
export LAUNCHER_BROWSER="$mock_bin/zen-bin"

reset_mock() {
    : >"$HYPRCTL_ACTIONS"
    rm -f -- "$HYPRCTL_LAUNCHED"
}

assert_geometry() {
    grep -Fq -- "hl.dsp.focus({ window = 'address:0xpopup' })" "$HYPRCTL_ACTIONS"
    grep -Fq -- "hl.dsp.window.float({ window = 'address:0xpopup', action = 'set' })" "$HYPRCTL_ACTIONS"
    grep -Fq -- "hl.dsp.window.resize({ window = 'address:0xpopup', x = 900, y = 600 })" "$HYPRCTL_ACTIONS"
    grep -Fq -- "hl.dsp.window.center({ window = 'address:0xpopup' })" "$HYPRCTL_ACTIONS"
    grep -Fq -- "hl.dsp.window.set_prop({ window = 'address:0xpopup', prop = 'dim_around', value = '1' })" "$HYPRCTL_ACTIONS"
}

# Pop Launcher must launch Zen through the Lua dispatcher and float the new client.
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen
grep -Eq -- "hl.dsp.exec_cmd(\\[\\[$LAUNCHER_BROWSER --no-remote --profile $XDG_RUNTIME_DIR/launcher-zen-popup\\.[^ ]+ --private-window\\]\\], \\{ float = true, size = \\{ 900, 600 \\}, center = true, dim_around = true \\}\\)" "$HYPRCTL_ACTIONS"
assert_geometry
printf 'PASS Pop Launcher launches Zen and applies floating geometry to its new client\n'

# Yazi's configured route uses the same adapter as Pop Launcher and preserves file paths.
reset_mock
file="$temporary_dir/a local page.html"
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen "$file"
printf -v quoted_file '%q' "$file"
grep -Eq -- "hl.dsp.exec_cmd(\\[\\[$LAUNCHER_BROWSER --no-remote --profile $XDG_RUNTIME_DIR/launcher-zen-popup\\.[^ ]+ --private-window $quoted_file\\]\\], \\{ float = true, size = \\{ 900, 600 \\}, center = true, dim_around = true \\}\\)" "$HYPRCTL_ACTIONS"
grep -Fq -- 'open-app-popup.sh" zen %s' "$LAUNCHER_HOME/yazi/yazi.toml"
assert_geometry
printf 'PASS Yazi uses Pop Launcher route, preserves paths with spaces, and floats the new client\n'

# Nautilus and generic desktop entries retain their launch commands.
reset_mock
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.gnome.Nautilus
grep -Fq -- 'hl.dsp.exec_cmd([[nautilus --new-window]], { float = true, size = { 900, 600 }, center = true, dim_around = true })' "$HYPRCTL_ACTIONS"
assert_geometry

reset_mock
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.example.Editor
grep -Fq -- 'hl.dsp.exec_cmd([[gtk-launch org.example.Editor]], { float = true, size = { 900, 600 }, center = true, dim_around = true })' "$HYPRCTL_ACTIONS"
assert_geometry
printf 'PASS Nautilus and generic desktop IDs use the Lua popup dispatcher\n'
