#!/usr/bin/env bash
set -euo pipefail

herdr_bin="${HERDR_BIN_PATH:-herdr}"
source_pane="${HERDR_PANE_ID:-}"

if [[ -z "$source_pane" ]]; then
	printf 'Codex Live Markdown must be opened from a focused Herdr pane.\n' >&2
	exit 1
fi

exec "$herdr_bin" plugin pane open \
	--plugin codex-live-md \
	--entrypoint live \
	--placement split \
	--target-pane "$source_pane" \
	--direction right \
	--env "CODEX_SOURCE_PANE=$source_pane" \
	--focus
