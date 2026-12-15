#!/usr/bin/env bash

# Symlink helpers use the shared installer message API. Load it when this
# module is sourced directly by maintenance scripts or regression tests.
if ! declare -F ui_success >/dev/null 2>&1; then
	_LINKERS_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
	source "$_LINKERS_ROOT/utils/ui"
	unset _LINKERS_ROOT
fi

CONFIG_HOME="${XDG_CONFIG_HOME:-}"
[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"

link_dot() {
	local source_path="$1"
	local dest_path="$2"

	[[ -e "$source_path" || -L "$source_path" ]] || return 1
	mkdir -p -- "$(dirname -- "$dest_path")" || return 1
	ln -sfn -- "$source_path" "$dest_path" || return 1
	INSTALL_LINKED_COUNT=$((${INSTALL_LINKED_COUNT:-0}+1))
	ui_success "Linked: $dest_path"
}

check_existing() {
	local source_path="$1"
	local dest_path="$2"
	local backup

	if [[ -L "$dest_path" ]] &&
		[[ "$(readlink -- "$dest_path")" == "$source_path" ]]; then
		INSTALL_ALREADY_LINKED_COUNT=$((${INSTALL_ALREADY_LINKED_COUNT:-0}+1))
		ui_success "Already linked: $dest_path"
		return 0
	fi

	if [[ -e "$dest_path" || -L "$dest_path" ]]; then
		ui_warn "Destination already exists: $dest_path"

		if ! ask_yes_no "$dest_path"; then
			ui_info "Skipped: $dest_path"
			return 2
		fi

		backup="$dest_path.backup.$(date +%Y%m%d-%H%M%S).$$"
		mv -- "$dest_path" "$backup" || {
			ui_error "Could not preserve existing destination: $dest_path"
			return 1
		}
		ui_info "Preserved previous file: $backup"
	fi

	if link_dot "$source_path" "$dest_path"; then
		return 0
	fi
	if [[ -n "$backup" && ( -e "$backup" || -L "$backup" ) ]]; then
		mv -- "$backup" "$dest_path" || ui_error "Could not restore previous destination: $backup"
	fi
	return 1
}

link_array() {
	local -n arr="$1"
	local dot tool_name destination
	local status=0
	local result

	for dot in "${arr[@]}"; do
		tool_name="${dot#*config/}"
		destination="$CONFIG_HOME/$tool_name"

		if [[ -e "$dot" || -L "$dot" ]]; then
			if check_existing "$dot" "$destination"; then
				:
			else
				result=$?

				if ((result != 2)); then
					ui_error "Failed to link: $dot"
					status=1
				fi
			fi
		else
			ui_warn "Source not found: $dot"
			status=1
		fi
	done

	return "$status"
}

prepare_tool_config_dir() {
	local source_dir="$1"
	local dest_dir="$2"
	local legacy_source="$3"
	local current_target

	# Older dotfiles versions linked the whole XDG directory. Remove only
	# that known managed link before creating a real directory for file links.
	if [[ -L "$dest_dir" ]]; then
		current_target="$(readlink -- "$dest_dir")"
		if [[ "$current_target" == "$source_dir" || "$current_target" == "$legacy_source" ]]; then
			rm -- "$dest_dir" || return 1
			ui_info "Migrated legacy tool config link: $dest_dir"
		else
			ui_error "Refusing to write through unmanaged config symlink: $dest_dir -> $current_target"
			return 1
		fi
	elif [[ -e "$dest_dir" && ! -d "$dest_dir" ]]; then
		ui_error "Tool config destination is not a directory: $dest_dir"
		return 1
	fi

	mkdir -p -- "$dest_dir"
}
			INSTALL_LINK_SKIPPED_COUNT=$((${INSTALL_LINK_SKIPPED_COUNT:-0}+1))
