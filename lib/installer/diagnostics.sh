#!/usr/bin/env bash


check_installation() {
	local failures=0 command_name path package missing_amd_packages=0
	local -a managed_paths=("$CONFIG_HOME/dotfiles/tools" "$CONFIG_HOME/nvim")
	ui_heading "Environment diagnostics"
	ui_kv "Platform" "$PLATFORM"
	for command_name in bash git; do
		if command -v "$command_name" >/dev/null 2>&1; then
			ui_success "Found $command_name"
		else
			ui_error "Missing required command: $command_name"
			failures=$((failures + 1))
		fi
	done
	[[ -d "$PROJECT_ROOT/config" ]] || { ui_error "Missing config directory"; failures=$((failures + 1)); }
	case "$PLATFORM" in
		freebsd)
			for command_name in pkg fetch sha256; do
				if command -v "$command_name" >/dev/null 2>&1; then
					ui_success "Found $command_name"
				else
					ui_error "Missing required command: $command_name"
					failures=$((failures + 1))
				fi
			done
			ui_step "Verifying every requested FreeBSD package"
			local missing_packages=0
			for package in "${FREEBSD_PACKAGES[@]}"; do
				if pkg info -e "$package" >/dev/null 2>&1; then
					ui_success "Installed: $package"
				else
					ui_error "Missing package: $package"
					missing_packages=$((missing_packages + 1))
				fi
			done
			if ((missing_packages > 0)); then
				ui_error "$missing_packages requested FreeBSD package(s) are missing; run ./install --install"
				failures=$((failures + missing_packages))
			fi
			if freebsd_has_amd_gpu; then
				ui_step "Verifying AMD graphics driver and firmware packages"
				for package in "${FREEBSD_AMD_PACKAGES[@]}"; do
					if pkg info -e "$package" >/dev/null 2>&1; then
						ui_success "Installed: $package"
					else
						ui_error "Missing AMD graphics package: $package"
						missing_amd_packages=$((missing_amd_packages + 1))
					fi
				 done
				if ((missing_amd_packages > 0)); then failures=$((failures + missing_amd_packages)); fi
			fi
			local -a required_commands=(zoxide lsd fzf starship rg fd bat btop fastfetch yazi lazygit nvim tmux kitty gmake)
			if [[ "${INSTALL_PROFILE:-desktop}" == desktop ]]; then
				required_commands+=(i3 i3status rofi dunst picom feh xclip Xorg startx xset xrandr playerctl flameshot copyq xsettingsd)
			fi
			for command_name in "${required_commands[@]}"; do
				if command -v "$command_name" >/dev/null 2>&1; then
					ui_success "Executable available: $command_name"
				else
					ui_error "Missing executable: $command_name"
					failures=$((failures + 1))
				fi
			done
			;;
		arch)
			if command -v pacman >/dev/null 2>&1; then
				ui_success "Found pacman"
			else
				ui_error "Missing pacman"
				failures=$((failures + 1))
			fi
			for package in "${ARCH_PACKAGES[@]}" "${AUR_PACKAGES[@]}"; do
				if [[ "$package" == "base-devel" ]]; then
					local -a group_packages=()
					mapfile -t group_packages < <(pacman -Sgq "$package" 2>/dev/null)
					if (("${#group_packages[@]}" > 0)) && pacman -Q "${group_packages[@]}" >/dev/null 2>&1; then
						ui_success "Installed package group: $package"
					else
						ui_error "Missing package group members: $package"
						failures=$((failures + 1))
					fi
				elif pacman -Q "$package" >/dev/null 2>&1; then
					ui_success "Installed: $package"
				else
					ui_error "Missing package: $package"
					failures=$((failures + 1))
				fi
			done
			if (("${#AUR_PACKAGES[@]}" > 0)); then
				if command -v paru >/dev/null 2>&1; then ui_success "AUR helper available"; else ui_error "Missing executable: paru"; failures=$((failures + 1)); fi
			fi
			local -a required_commands=(zsh fish zoxide starship rg fd bat fastfetch fzf yazi lazygit nvim tmux kitty)
			if [[ "${INSTALL_PROFILE:-desktop}" != minimal ]]; then
				required_commands+=(clang clangd lldb cmake ninja node npm python)
			fi
			if [[ "${INSTALL_PROFILE:-desktop}" == desktop ]]; then
				if [[ "${INSTALL_COMPOSITOR:-hyprland}" == i3 ]]; then
					required_commands+=(i3 i3status rofi dunst picom feh xclip Xorg startx xset xrandr playerctl flameshot copyq xsettingsd nm-applet dex)
				else
					required_commands+=(Hyprland waybar hyprlock hypridle hyprlauncher)
				fi
				required_commands+=(ffmpeg mpv)
			fi
			for command_name in "${required_commands[@]}"; do
			for command_name in "${required_commands[@]}"; do
				if command -v "$command_name" >/dev/null 2>&1; then
					ui_success "Executable available: $command_name"
				else
					ui_error "Missing executable: $command_name"
					failures=$((failures + 1))
				fi
			done
			;;
		termux)
			if [[ -n "${PREFIX:-}" && -x "$PREFIX/bin/pkg" ]]; then
				ui_success "Termux package manager is available"
			else
				ui_error "Termux pkg is unavailable"
				failures=$((failures + 1))
			fi
			if ! command -v dpkg-query >/dev/null 2>&1; then
				ui_error "Missing dpkg-query; cannot verify the Termux package database"
				failures=$((failures + 1))
			else
				for package in "${TERMUX_PACKAGES[@]}"; do
					if [[ "$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null || true)" == "installed" ]]; then
						ui_success "Installed: $package"
					else
						ui_error "Missing package: $package"
						failures=$((failures + 1))
					fi
				done
			fi
			local -a required_commands=(zsh fish zoxide starship rg fd bat fastfetch fzf yazi nvim tmux lazygit go)
			if [[ "${INSTALL_PROFILE:-terminal}" != minimal ]]; then
				required_commands+=(clang lldb cmake node npm python)
			fi
			for command_name in "${required_commands[@]}"; do
				if command -v "$command_name" >/dev/null 2>&1; then
					ui_success "Executable available: $command_name"
				else
					ui_error "Missing executable: $command_name"
					failures=$((failures + 1))
				fi
			done
			;;
		*) ui_error "Unsupported platform: $PLATFORM"; failures=$((failures + 1)) ;;
	esac
	if [[ "$PLATFORM" == freebsd && "${INSTALL_PROFILE:-desktop}" == desktop ]] ||
		[[ "$PLATFORM" == arch && "${INSTALL_PROFILE:-desktop}" == desktop && "${INSTALL_COMPOSITOR:-hyprland}" == i3 ]]; then
		managed_paths+=("$CONFIG_HOME/i3")
	elif [[ "$PLATFORM" == arch && "${INSTALL_PROFILE:-desktop}" == desktop ]]; then
		managed_paths+=("$CONFIG_HOME/hypr" "$CONFIG_HOME/waybar")
	fi
	for path in "${managed_paths[@]}"; do
		if [[ -L "$path" && ! -e "$path" ]]; then
			ui_error "Broken managed path: $path"
			failures=$((failures + 1))
		elif [[ -e "$path" ]]; then
			ui_success "Present: $path"
		else
			ui_info "Not linked yet: $path"
		fi
	done
	if { [[ "$PLATFORM" == freebsd && "${INSTALL_PROFILE:-desktop}" == desktop ]] || [[ "$PLATFORM" == arch && "${INSTALL_PROFILE:-desktop}" == desktop && "${INSTALL_COMPOSITOR:-hyprland}" == i3 ]]; } && command -v i3 >/dev/null 2>&1 && [[ -f "$PROJECT_ROOT/config/i3/config" ]]; then
		i3 -C -c "$PROJECT_ROOT/config/i3/config" >/dev/null 2>&1 && ui_success "i3 configuration parses" || { ui_error "i3 configuration parser failed"; failures=$((failures + 1)); }
	fi
	if ((failures > 0)); then
		ui_error "$failures diagnostic issue(s) found"
		return 1
	fi
	ui_success "No blocking installation issues found"
}
