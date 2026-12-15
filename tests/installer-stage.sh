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
echo "PASS stage output capture, live persistent logging, and failure status"
