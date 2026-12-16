#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
TMPDIR="$tmp"
export TMPDIR
trap 'rm -rf "$tmp"' EXIT
source "$ROOT/utils/ui"
source "$ROOT/lib/installer/stages.sh"
UI_INTERACTIVE=0 UI_VERBOSE=0 UI_QUIET=1
INSTALL_COMMAND=full
INSTALL_RUN_LOG="$tmp/run.log"
INSTALL_STAGE_INDEX=0 INSTALL_STAGE_TOTAL=2
INSTALL_COMPLETED=() INSTALL_FAILED=() INSTALL_SKIPPED=()
run_stage "Successful test stage" bash -c 'printf "stage output\n"'
[[ "${INSTALL_COMPLETED[0]}" == "Successful test stage" ]]
grep -Fq 'stage output' "$INSTALL_RUN_LOG"
if run_stage "Package transaction failure" bash -c 'printf "deliberate failure\n" >&2; exit 23'; then
	echo "FAIL failing stage returned success" >&2
	exit 1
else
	status=$?
	[[ "$status" == 23 ]]
fi
[[ "${INSTALL_FAILED[0]}" == "Package transaction failure" ]]
grep -Fq 'deliberate failure' "$INSTALL_RUN_LOG"
if run_stage "Missing command test" dotfiles_command_that_does_not_exist; then
	echo "FAIL missing command unexpectedly succeeded" >&2
	exit 1
else
	status=$?
	[[ "$status" == 127 ]]
fi
if run_stage "Permission failure test" bash -c 'exit 126'; then
	echo "FAIL permission failure unexpectedly succeeded" >&2
	exit 1
else
	status=$?
	[[ "$status" == 126 ]]
fi
[[ "${#INSTALL_FAILED[@]}" == 3 ]]
! find "$tmp" -name "*.fifo" -print -quit | grep -q .

# Verbose mode streams captured stage output; normal mode keeps it in the log.
INSTALL_STAGE_INDEX=0 INSTALL_STAGE_TOTAL=1 UI_STAGE_RENDERED=0 UI_STAGE_NAMES=() UI_STAGE_STATES=()
UI_MODE=MENU UI_QUIET=0 UI_VERBOSE=1
verbose_output="$(run_stage "Verbose output test" bash -c 'printf "verbose payload\\n"')"
grep -Fq "verbose payload" <<<"$verbose_output"
INSTALL_STAGE_INDEX=0
INSTALL_STAGE_TOTAL=1
UI_STAGE_RENDERED=0
UI_STAGE_NAMES=()
UI_STAGE_STATES=()
UI_MODE=MENU UI_QUIET=0 UI_VERBOSE=0
normal_output="$(run_stage "Captured output test" bash -c 'printf "hidden payload\\n"')"
! grep -Fq "hidden payload" <<<"$normal_output"
grep -Fq "hidden payload" "$INSTALL_RUN_LOG"

echo "PASS stage output capture, verbose streaming, and failure status"
