#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"\nTMPDIR="$tmp"\nexport TMPDIR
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
if run_stage "Failing test stage" bash -c 'printf "deliberate failure\n" >&2; exit 23'; then
	echo "FAIL failing stage returned success" >&2
	exit 1
else
	status=$?
	[[ "$status" == 23 ]]
fi
[[ "${INSTALL_FAILED[0]}" == "Failing test stage" ]]
grep -Fq 'deliberate failure' "$INSTALL_RUN_LOG"
! find "$tmp" -name "*.fifo" -print -quit | grep -q .
echo "PASS stage output capture, live persistent logging, and failure status"
