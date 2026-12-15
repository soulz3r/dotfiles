#!/usr/bin/env bash

link_legacy_cleanup() {
	local legacy_link="$CONFIG_HOME/yazi"
	local old_source="$CONFIG_DIR/yazi"

	# Remove only the old installer-created symlink, never a real user config.
	if [[ -L "$legacy_link" ]] &&
		[[ "$(readlink -- "$legacy_link")" == "$old_source" ]]; then
		rm -- "$legacy_link" || return 1
		ui_info "Removed legacy Yazi config link: $legacy_link"
	fi
}
