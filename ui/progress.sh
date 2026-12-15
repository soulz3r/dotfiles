#!/usr/bin/env bash
ui_stage_plan() { UI_STAGE_TOTAL="$#"; UI_STAGE_NAMES=("$@"); UI_STAGE_STATES=(); local x; for x in "$@"; do UI_STAGE_STATES+=(pending); done; }
ui_stage() {
	local index="$1" total="$2" label="$3"
	UI_STAGE_TOTAL="$total"; UI_SECTION="$label"
	while (("${#UI_STAGE_NAMES[@]}"<index)); do UI_STAGE_NAMES+=("Stage ${#UI_STAGE_NAMES[@]}"); UI_STAGE_STATES+=(pending); done
	UI_STAGE_NAMES[index-1]="$label"; UI_STAGE_STATES[index-1]=running
	((UI_QUIET)) || { printf '\nPlatform  %s     Profile  %s\n' "$UI_PLATFORM" "${INSTALL_PROFILE:-desktop}"; printf '[%s/%s] %s  %s running\n' "$index" "$total" "$label" "$UI_GLYPH_RUNNING"; }
}
ui_stage_result() {
	local index="$1" state="$2"
	((index>0 && index<=${#UI_STAGE_STATES[@]})) && UI_STAGE_STATES[index-1]="$state"
}
ui_tick() { :; }
