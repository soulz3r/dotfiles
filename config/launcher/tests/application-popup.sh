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
export XDG_DATA_HOME="$temporary_dir/data"

reset_mock() {
    : >"$HYPRCTL_ACTIONS"
    rm -f -- "$HYPRCTL_LAUNCHED"
}

assert_first_map_only() {
    grep -Fq -- "hl.dsp.focus({ window = 'address:0xpopup' })" "$HYPRCTL_ACTIONS"
    ! grep -Fq -- "hl.dsp.window.float(" "$HYPRCTL_ACTIONS"
    ! grep -Fq -- "hl.dsp.window.resize(" "$HYPRCTL_ACTIONS"
    ! grep -Fq -- "hl.dsp.window.center(" "$HYPRCTL_ACTIONS"
    ! grep -Fq -- "hl.dsp.window.set_prop(" "$HYPRCTL_ACTIONS"
}

# Pop Launcher launches Zen with first-map floating rules only.
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen
grep -Fq -- "hl.dsp.exec_cmd([[$LAUNCHER_BROWSER --no-remote --profile $XDG_DATA_HOME/zen-popup-profile --private-window]], { float = true, size = { 900, 600 }, center = true, dim_around = true })" "$HYPRCTL_ACTIONS"
assert_first_map_only
printf 'PASS Pop Launcher launches Zen with first-map floating only\n'

# Yazi's configured route uses the same adapter and preserves file paths.
reset_mock
file="$temporary_dir/a local page.html"
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen "$file"
printf -v quoted_file '%q' "$file"
grep -Fq -- "hl.dsp.exec_cmd([[$LAUNCHER_BROWSER --no-remote --profile $XDG_DATA_HOME/zen-popup-profile --private-window $quoted_file]], { float = true, size = { 900, 600 }, center = true, dim_around = true })" "$HYPRCTL_ACTIONS"
grep -Fq -- 'open-app-popup.sh" zen %s' "$LAUNCHER_HOME/yazi/yazi.toml"
assert_first_map_only
printf 'PASS Yazi uses the first-map popup route and preserves paths with spaces\n'

# Nautilus and generic desktop entries retain their launch commands.
reset_mock
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.gnome.Nautilus
grep -Fq -- 'hl.dsp.exec_cmd([[nautilus --new-window]], { float = true, size = { 900, 600 }, center = true, dim_around = true })' "$HYPRCTL_ACTIONS"
assert_first_map_only

reset_mock
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.example.Editor
grep -Fq -- 'hl.dsp.exec_cmd([[gtk-launch org.example.Editor]], { float = true, size = { 900, 600 }, center = true, dim_around = true })' "$HYPRCTL_ACTIONS"
assert_first_map_only
printf 'PASS Nautilus and generic desktop IDs use first-map floating only\n'
