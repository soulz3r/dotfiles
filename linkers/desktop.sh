#!/usr/bin/env bash

link_i3() {
	local source_dir="$CONFIG_DIR/i3"
	local dest_dir="$CONFIG_HOME/i3"
	local source_file relative dest_file backup current_target

	[[ -d "$source_dir" ]] || {
		ui_error "i3 configuration source not found: $source_dir"
		return 1
	}

	# Never write through an unrelated config symlink.
	if [[ -L "$dest_dir" ]]; then
		current_target="$(readlink -- "$dest_dir")"
		if [[ "$current_target" == "$source_dir" ]]; then
			rm -- "$dest_dir" || return 1
		else
			ui_error "Refusing to write through unmanaged i3 config symlink: $dest_dir -> $current_target"
			return 1
		fi
	elif [[ -e "$dest_dir" && ! -d "$dest_dir" ]]; then
		ui_error "i3 config destination is not a directory: $dest_dir"
		return 1
	fi
	mkdir -p -- "$dest_dir" || return 1

	while IFS= read -r -d '' source_file; do
		relative="${source_file#"$source_dir"/}"
		dest_file="$dest_dir/$relative"
		mkdir -p -- "$(dirname -- "$dest_file")" || return 1

		if [[ -L "$dest_file" ]] && [[ "$(readlink -- "$dest_file")" == "$source_file" ]]; then
			ui_success "Already linked: $dest_file"
		elif [[ -e "$dest_file" || -L "$dest_file" ]]; then
			ui_warn "Destination already exists: $dest_file"
			if ask_yes_no; then
				backup="$dest_file.backup.$(date +%Y%m%d-%H%M%S).$$"
				mv -- "$dest_file" "$backup" || return 1
				ui_info "Preserved previous file: $backup"
				if ! link_dot "$source_file" "$dest_file"; then
					mv -- "$backup" "$dest_file" || ui_error "Could not restore previous i3 config: $backup"
					return 1
				fi
			else
				ui_info "Skipped: $dest_file"
			fi
		else
			link_dot "$source_file" "$dest_file" || return 1
		fi
	done < <(find "$source_dir" -type f -print0)

	ui_success "Merged i3 configuration into $dest_dir"
}

link_xinitrc() {
	local source_file="$CONFIG_DIR/i3/xinitrc"
	local dest_file="$HOME/.xinitrc"
	local status

	[[ -f "$source_file" ]] || {
		ui_error "Xinit startup file is missing: $source_file"
		return 1
	}

	if check_existing "$source_file" "$dest_file"; then
		return 0
	else
		status=$?
		((status == 2)) && return 0
		return 1
	fi
}

install_gpp0_wakeup_fix() {
	local unit_source="$PROJECT_ROOT/config/systemd/dotfiles-disable-gpp0-wakeup.service"
	local unit_dest="/etc/systemd/system/dotfiles-disable-gpp0-wakeup.service"

	[[ -f "$unit_source" ]] || {
		ui_error "GPP0 systemd service not found: $unit_source"
		return 1
	}

	[[ "$PLATFORM" == "arch" ]] || {
		ui_error "The GPP0 wakeup workaround is supported only on Arch Linux"
		return 1
	}
	command -v systemctl >/dev/null 2>&1 || {
		ui_error "systemctl is unavailable; this optional workaround requires systemd"
		return 1
	}
	[[ -r /dev/tty ]] || {
		ui_error "The GPP0 workaround requires an interactive terminal"
		return 1
	}
	if ((UI_INTERACTIVE)); then
		if ! ui_confirm "Enable the hardware-specific GPP0 workaround?"; then
			ui_info "Skipped GPP0 wakeup workaround"
			return 0
		fi
	else
		local answer
		printf 'Enable the hardware-specific GPP0 wakeup workaround? [y/N]: ' >/dev/tty
		IFS= read -r answer </dev/tty || answer=
		case "${answer,,}" in
			y | yes) ;;
			*)
				ui_info "Skipped GPP0 wakeup workaround"
				return 0
				;;
		esac
	fi

	ui_step "Installing persistent GPP0 wakeup workaround"
	run_privileged install -D -m 644 "$unit_source" "$unit_dest" || return 1
	run_privileged install -D -m 755 "$PROJECT_ROOT/config/systemd/disable-gpp0-wakeup" /usr/local/libexec/dotfiles-disable-gpp0-wakeup || return 1
	run_privileged systemctl daemon-reload || return 1
	run_privileged systemctl enable --now dotfiles-disable-gpp0-wakeup.service || return 1
	ui_success "GPP0 wakeup workaround enabled at boot"
}
