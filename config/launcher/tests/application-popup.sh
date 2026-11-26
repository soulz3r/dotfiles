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
printf '%s\n' "$*" >>"$HYPRCTL_ACTIONS"
MOCK

cat >"$mock_bin/nautilus" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/zen-bin" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/gtk-launch" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

chmod +x "$mock_bin/"*

export PATH="$mock_bin:$PATH"
export HYPRCTL_ACTIONS="$temporary_dir/actions"
export LAUNCHER_BROWSER="$mock_bin/zen-bin"

# Pop Launcher must request a fresh Zen private window.
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen
grep -Fq -- "dispatch exec [float; size 900 600; center; dimaround] $LAUNCHER_BROWSER --new-window --private-window" "$HYPRCTL_ACTIONS"

# Yazi's file opener uses the same helper and preserves paths with spaces.
: >"$HYPRCTL_ACTIONS"
file="$temporary_dir/a local page.html"
bash "$LAUNCHER_HOME/integrations/hyprland/open-zen-private.sh" "$file"
printf -v quoted_file '%q' "$file"
grep -Fq -- "dispatch exec [float; size 900 600; center; dimaround] $LAUNCHER_BROWSER --new-window --private-window $quoted_file" "$HYPRCTL_ACTIONS"

# Nautilus and other desktop entries retain their launch commands.
: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.gnome.Nautilus
grep -Fq -- 'dispatch exec [float; size 900 600; center; dimaround] nautilus --new-window' "$HYPRCTL_ACTIONS"

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.example.Editor
grep -Fq -- 'dispatch exec [float; size 900 600; center; dimaround] gtk-launch org.example.Editor' "$HYPRCTL_ACTIONS"

printf 'PASS Pop Launcher opens Zen in a new private floating window\n'
printf 'PASS Yazi opens HTML paths in Zen, preserving spaces\n'
printf 'PASS Nautilus and generic desktop IDs use the floating dispatcher\n'
