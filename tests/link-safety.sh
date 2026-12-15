#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEST_ROOT"' EXIT

# Linking helpers use the shared installer UI in production. Keep these tests
# independent from terminal rendering and capture only their exit behavior.
ui_heading() { :; }
ui_step() { :; }
ui_success() { :; }
ui_info() { :; }
ui_warn() { :; }
ui_error() { :; }
ui_kv() { :; }
ui_divider() { :; }

export HOME="$TEST_ROOT/home"
export XDG_CONFIG_HOME="$HOME/.config"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

source "$ROOT/utils/common"
source "$ROOT/utils/symlinks"

source_file="$TEST_ROOT/source.conf"
destination="$TEST_ROOT/config.conf"
printf 'managed config\n' > "$source_file"
printf 'user config must survive\n' > "$destination"

ask_yes_no() { return 0; }
check_existing "$source_file" "$destination"
[[ -L "$destination" ]] || { printf 'FAIL replacement did not create a managed symlink\n' >&2; exit 1; }
backup="$(find "$TEST_ROOT" -maxdepth 1 -name 'config.conf.backup.*' -type f -print -quit)"
[[ -n "$backup" ]] || { printf 'FAIL existing config was not backed up\n' >&2; exit 1; }
[[ "$(cat "$backup")" == "user config must survive" ]] || { printf 'FAIL backup content changed\n' >&2; exit 1; }

rm -f -- "$destination"
printf 'leave this file alone\n' > "$destination"
ask_yes_no() { return 1; }
if check_existing "$source_file" "$destination"; then
    printf 'FAIL declined replacement unexpectedly succeeded\n' >&2
    exit 1
else
    status=$?
    [[ "$status" -eq 2 ]] || { printf 'FAIL declined replacement returned %s\n' "$status" >&2; exit 1; }
fi
[[ "$(cat "$destination")" == "leave this file alone" ]] || { printf 'FAIL declined replacement changed the user file\n' >&2; exit 1; }

# --ask is one batch decision, not one prompt per existing path.
source "$ROOT/utils/common"
UI_ASK=1 UI_ASK_DECIDED=0 UI_ASK_APPROVED=0
confirm_calls=0
ui_confirm() { confirm_calls=$((confirm_calls+1)); return 0; }
ask_yes_no "$TEST_ROOT/first"
ask_yes_no "$TEST_ROOT/second"
[[ "$confirm_calls" -eq 1 ]] || { printf 'FAIL batch overwrite prompted %s times\n' "$confirm_calls" >&2; exit 1; }

printf 'PASS config replacement backups, safe decline, and batch overwrite confirmation\n'
