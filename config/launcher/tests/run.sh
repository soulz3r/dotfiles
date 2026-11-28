#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"

command -v python3 >/dev/null 2>&1 || {
    printf 'Tests require python3 (Unix socket fixture).\n' >&2
    exit 1
}
command -v jq >/dev/null 2>&1 || {
    printf 'Tests require jq (launcher configuration).\n' >&2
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

python3 -c 'import ast, pathlib; ast.parse(pathlib.Path("'"$LAUNCHER_HOME"'/bin/desktop-launch.py").read_text())'
printf 'PASS Python syntax\n'
bash "$TEST_DIR/application-discovery.sh"
bash "$TEST_DIR/desktop-launch.sh"
bash "$TEST_DIR/fzf-lifecycle.sh"
bash "$TEST_DIR/application-popup.sh"
bash "$TEST_DIR/application-manager.sh"
bash "$TEST_DIR/session-controller.sh"
bash "$TEST_DIR/sessions-menu.sh"
printf 'All launcher tests passed.\n'
