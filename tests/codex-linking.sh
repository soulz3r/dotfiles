#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$BASH_SOURCE[0]")/.." && pwd)"
TEMP_HOME="$(mktemp -d)"
trap 'rm -rf -- "$TEMP_HOME"' EXIT

export HOME="$TEMP_HOME/home"
export CODEX_HOME="$TEMP_HOME/codex-home"
CONFIG_DIR="$ROOT/config"
mkdir -p "$HOME" "$CODEX_HOME/rules" "$HOME/.agents/skills"

ui_success() { :; }
ui_warn() { :; }
ui_info() { :; }
ui_error() { printf 'ERROR %s\n' "$*" >&2; }
ask_yes_no() { return 1; }

source "$ROOT/utils/symlinks"

printf 'keep me\n' >"$CODEX_HOME/runtime-state.json"
printf 'user rule\n' >"$CODEX_HOME/rules/user.rules"
mkdir -p "$HOME/.agents/skills/user-skill"
printf 'user skill\n' >"$HOME/.agents/skills/user-skill/SKILL.md"

link_codex

[[ -L "$CODEX_HOME/config.toml" ]]
[[ -L "$CODEX_HOME/AGENTS.md" ]]
[[ -L "$CODEX_HOME/rules/default.rules" ]]
for skill in c-development terminal-tools dotfiles; do
	[[ -L "$HOME/.agents/skills/$skill" ]]
done
[[ "$(cat "$CODEX_HOME/runtime-state.json")" == "keep me" ]]
[[ "$(cat "$CODEX_HOME/rules/user.rules")" == "user rule" ]]
[[ -f "$HOME/.agents/skills/user-skill/SKILL.md" ]]

link_codex
[[ "$(cat "$CODEX_HOME/runtime-state.json")" == "keep me" ]]
[[ "$(cat "$CODEX_HOME/rules/user.rules")" == "user rule" ]]

rm "$CODEX_HOME/config.toml"
printf 'private local config\n' >"$CODEX_HOME/config.toml"
link_codex
[[ ! -L "$CODEX_HOME/config.toml" ]]
[[ "$(cat "$CODEX_HOME/config.toml")" == "private local config" ]]

if CODEX_HOME="relative-codex-home" link_codex; then
	printf 'FAIL relative CODEX_HOME was accepted\n' >&2
	exit 1
fi
[[ ! -e "$ROOT/relative-codex-home" ]]

grep -Fq 'approval_policy = "on-request"' "$ROOT/config/codex/config.toml"
grep -Fq 'sandbox_mode = "workspace-write"' "$ROOT/config/codex/config.toml"
grep -Fq 'A clear user request to implement' "$ROOT/config/codex/AGENTS.md"
! grep -Fq 'All work is read-only' "$ROOT/config/codex/AGENTS.md"
grep -Fq 'When I explicitly ask for implementation' "$ROOT/config/codex/skills/c-development/SKILL.md"

printf 'PASS Codex linking, workspace permissions, idempotency, and user-state preservation\n'
