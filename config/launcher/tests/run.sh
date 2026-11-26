#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"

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
printf 'All launcher tests passed.\n'
