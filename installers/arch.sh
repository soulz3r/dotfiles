#!/usr/bin/env bash

install_paru() {
	local build_dir status command_name

	if command -v paru >/dev/null 2>&1; then
		ui_success 'Paru already installed'
		return 0
	fi
	for command_name in git makepkg; do
		if ! command -v "$command_name" >/dev/null 2>&1; then
			ui_error "Cannot build Paru: $command_name is not installed"
			return 1
		fi
	done

	build_dir="$(mktemp -d "${TMPDIR:-/tmp}/paru.XXXXXX")" || return 1
	ui_step "Cloning the Paru build files"
	if ! git clone https://aur.archlinux.org/paru.git "$build_dir"; then
		rm -rf -- "$build_dir"
		return 1
	fi

	(cd "$build_dir" && makepkg -si)
	status=$?
	rm -rf -- "$build_dir"
	return "$status"
}

install_aur_packages() {
	if ! command -v paru >/dev/null 2>&1; then
		ui_error 'Paru is not installed'
		return 1
	fi
	if ! command -v pacman >/dev/null 2>&1; then
		ui_error 'pacman is not installed; cannot inspect AUR package state'
		return 1
	fi

	# Remove either previous unhinted package name before installing the hinted AUR build.
	local -a old_maple_packages=()
	local old_package

	for old_package in maplemono-nf-unhinted ttf-maplemono-nf-unhinted; do
		if pacman -Q "$old_package" >/dev/null 2>&1; then
			old_maple_packages+=("$old_package")
		fi
	done

	if (("${#old_maple_packages[@]}" > 0)); then
		paru -R "${old_maple_packages[@]}" || return 1
	fi

	local -a not_installed=()
	local package

	for package in "${AUR_PACKAGES[@]}"; do
		if ! pacman -Q "$package" >/dev/null 2>&1; then
			not_installed+=("$package")
		fi
	done

	if (("${#not_installed[@]}" == 0)); then
		ui_success 'All AUR packages are already installed'
		return 0
	fi

	ui_step "Installing AUR packages"
	paru -S --needed "${not_installed[@]}"
}

install_arch_fonts() {
	if ! command -v paru >/dev/null 2>&1; then
		ui_error "Paru is required to install the optional Maple Mono font"
		return 1
	fi
	if pacman -Q maplemono-nf >/dev/null 2>&1; then
		ui_info "Maple Mono NF is already installed"
		return 0
	fi
	ui_step "Installing optional Maple Mono NF font"
	paru -S --needed maplemono-nf || return 1
	INSTALL_FONT_INSTALLED=1
}

install_arch_cliamp() {
	if pacman -Q cliamp >/dev/null 2>&1; then
		ui_info "CLIAMP is already installed"
		return 0
	fi
	install_paru || return 1
	ui_step "Installing optional CLIAMP from the AUR"
	paru -S --needed cliamp
}
