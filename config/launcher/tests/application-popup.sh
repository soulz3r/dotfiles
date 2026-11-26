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
printf '%s\\n' "$*" >>"$HYPRCTL_ACTIONS"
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
export LAUNCHER_BROWSER="$mock_bin/zen-bin"

# These are the exact IDs emitted by lib/applications.sh (without .desktop).
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen

grep -Fq -- "dispatch exec [float; size 900 600; center; dimaround] $LAUNCHER_BROWSER --private-window" "$HYPRCTL_ACTIONS"

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.gnome.Nautilus
grep -Fq -- 'dispatch exec [float; size 900 600; center; dimaround] nautilus --new-window' "$HYPRCTL_ACTIONS"

printf 'PASS launcher desktop IDs route Zen to a private floating window\\n'
printf 'PASS launcher desktop IDs route Nautilus to a new floating window\\n'
