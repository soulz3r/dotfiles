#!/usr/bin/env bash
_UI_APP_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$_UI_APP_ROOT/theme.sh"
source "$_UI_APP_ROOT/header.sh"
source "$_UI_APP_ROOT/terminal.sh"
source "$_UI_APP_ROOT/status.sh"
source "$_UI_APP_ROOT/progress.sh"
source "$_UI_APP_ROOT/prompt.sh"
source "$_UI_APP_ROOT/menu.sh"
source "$_UI_APP_ROOT/plan.sh"
source "$_UI_APP_ROOT/failure.sh"
source "$_UI_APP_ROOT/summary.sh"
ui_transition() {
	local next="$1" allowed=0
	case "$UI_MODE:$next" in
		MENU:MENU|MENU:ADVANCED|MENU:PLAN|MENU:RUNNING|MENU:SUMMARY|ADVANCED:MENU|ADVANCED:PLAN|ADVANCED:SUMMARY|PLAN:CONFIRM|PLAN:RUNNING|PLAN:SUMMARY|CONFIRM:RUNNING|CONFIRM:SUMMARY|RUNNING:RUNNING|RUNNING:CONFIRM|RUNNING:FAILED|RUNNING:SUMMARY|FAILED:RUNNING|FAILED:SUMMARY|SUMMARY:MENU|SUMMARY:SUMMARY) allowed=1;;
	esac
	if ((allowed)); then UI_MODE="$next"; return 0; fi
	ui_error "Invalid installer UI transition: $UI_MODE -> $next"
	return 1
}
unset _UI_APP_ROOT
