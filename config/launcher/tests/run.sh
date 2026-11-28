#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"

command -v python3 >/dev/null 2>&1 || {
    printf 'Tests require python3 (Unix socket fixture).\n' >&2
    exit 1
}
command -v jq >/dev/null 2>&1 || {
    printf 'Tests require jq (same dependency as launcherctl).\n' >&2
    exit 1
}

mapfile -d '' -t shell_files < <(
    {
        find "$LAUNCHER_HOME/bin" -type f -print0
        find "$LAUNCHER_HOME/lib" "$LAUNCHER_HOME/integrations" \
            "$LAUNCHER_HOME/yazi/scripts" "$LAUNCHER_HOME/tests" \
            -type f -name '*.sh' -print0
    }
)

bash -n "${shell_files[@]}"
printf 'PASS shell syntax (%d files)\n' "${#shell_files[@]}"

bash "$TEST_DIR/application-discovery.sh"
bash "$TEST_DIR/fzf-lifecycle.sh"
bash "$TEST_DIR/neovim-toggle.sh"
bash "$TEST_DIR/btop-toggle.sh"
bash "$TEST_DIR/application-popup.sh"
bash "$TEST_DIR/cliamp-toggle.sh"
bash "$TEST_DIR/yazi-toggle.sh"
bash "$TEST_DIR/boxtube-toggle.sh"
bash "$TEST_DIR/popup-geometry.sh"
bash "$TEST_DIR/session-controller.sh"
bash "$TEST_DIR/sessions-menu.sh"
printf 'All launcher tests passed.\n'
