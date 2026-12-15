#!/usr/bin/env bash
# Shared UI state and glyph vocabulary. No terminal control sequences live here.
UI_INTERACTIVE=0 UI_OUTPUT_FD=1 UI_COLUMNS=80 UI_LINES=24
UI_PLATFORM="unknown" UI_SECTION="Preparing installer"
UI_STAGE_TOTAL=0 UI_STAGE_NAMES=() UI_STAGE_STATES=()
UI_EVENTS=() UI_LOGS=() UI_META=()
UI_MENU_RESULT="" UI_CONFIRM_RESULT=0
UI_VERBOSE="${UI_VERBOSE:-0}" UI_QUIET="${UI_QUIET:-0}"
UI_YES="${UI_YES:-0}" UI_FORCE="${UI_FORCE:-0}" UI_ASK="${UI_ASK:-0}"
