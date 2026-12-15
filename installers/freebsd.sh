#!/usr/bin/env bash

ensure_freebsd_deno() {
	if ! command -v deno >/dev/null 2>&1; then
		ui_step "Installing the Deno JavaScript runtime"
		run_privileged pkg install -U -y deno || {
			ui_error "Could not install Deno from the configured FreeBSD repositories"
			return 1
		}
	fi

	command -v deno >/dev/null 2>&1 || {
		ui_error "Deno installation completed, but the deno executable is still unavailable"
		return 1
	}

	ui_step "Updating the Deno JavaScript runtime from the configured FreeBSD repository"
	run_privileged pkg upgrade -y deno || {
		ui_error "Could not update Deno; yt-dlp's JavaScript challenge solver needs a supported runtime"
		return 1
	}

	deno --version >/dev/null 2>&1 || {
		ui_error "Deno is installed but failed its runtime check"
		return 1
	}
}

install_yt_dlp_freebsd() {
	local data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
	local install_dir="$data_home/dotfiles/yt-dlp"
	local venv="$install_dir/venv"
	local bin_dir="$HOME/.local/bin"
	local wrapper="$bin_dir/yt-dlp"
	local wrapper_tmp

	# XDG_DATA_HOME must be absolute. Fall back to the standard location if it is not.
	[[ "$data_home" == /* ]] || data_home="$HOME/.local/share"
	install_dir="$data_home/dotfiles/yt-dlp"
	venv="$install_dir/venv"

	command -v python3 >/dev/null 2>&1 || {
		ui_error "Python 3 is required to manage the upstream yt-dlp environment"
		return 1
	}
	ensure_freebsd_deno || return 1

	mkdir -p "$install_dir" "$bin_dir" || return 1

	# Recreate only our managed venv if its interpreter disappeared after a
	# Python package upgrade. Never install Python packages into the system.
	if [[ -e "$venv" ]] && ! "$venv/bin/python" --version >/dev/null 2>&1; then
		ui_warn "The managed yt-dlp virtual environment is stale; recreating it"
		rm -rf -- "$venv" || return 1
	fi
	if [[ ! -x "$venv/bin/python" ]]; then
		ui_step "Creating the isolated yt-dlp Python environment"
		python3 -m venv "$venv" || {
			ui_error "Could not create the yt-dlp virtual environment"
			return 1
		}
	fi

	ui_step "Installing or updating upstream yt-dlp with its EJS solver"
	if ! "$venv/bin/python" -m pip install --upgrade "yt-dlp[default]"; then
		ui_error "Could not install or update upstream yt-dlp"
		return 1
	fi

	"$venv/bin/yt-dlp" --version >/dev/null 2>&1 || {
		ui_error "The managed yt-dlp executable failed its version check"
		return 1
	}
	"$venv/bin/python" -m pip show yt-dlp-ejs >/dev/null 2>&1 || {
		ui_error "yt-dlp-ejs is missing; the YouTube challenge solver is not complete"
		return 1
	}
	deno --version >/dev/null 2>&1 || {
		ui_error "Deno failed its runtime check"
		return 1
	}

	# Keep a stable executable path for CLIAMP without shadowing or replacing
	# FreeBSD's pkg-managed /usr/local/bin/yt-dlp or an unrelated user script.
	if [[ -e "$wrapper" || -L "$wrapper" ]] &&
		! grep -Fqx '# managed by soulz3r/dotfiles: FreeBSD yt-dlp' "$wrapper" 2>/dev/null; then
		ui_error "Refusing to replace an unmanaged file at $wrapper"
		ui_info "Move that file yourself or change ytdlp_path in config/cliamp/config.toml"
		return 1
	fi

	wrapper_tmp="$(mktemp "$bin_dir/.yt-dlp.XXXXXX")" || return 1
	cat >"$wrapper_tmp" <<'EOF'
#!/bin/sh
# managed by soulz3r/dotfiles: FreeBSD yt-dlp
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
case "$data_home" in
	/*) ;;
	*) data_home="$HOME/.local/share" ;;
esac
exec "$data_home/dotfiles/yt-dlp/venv/bin/yt-dlp" "$@"
EOF
	chmod 755 "$wrapper_tmp" && mv -f "$wrapper_tmp" "$wrapper" || {
		rm -f -- "$wrapper_tmp"
		ui_error "Could not install the managed yt-dlp launcher"
		return 1
	}

	ui_success "Managed yt-dlp $("$wrapper" --version) with EJS and Deno is ready"
	ui_info "CLIAMP will use $wrapper; the pkg-managed yt-dlp remains untouched"
}

ensure_freebsd_pkgconf() {
	if command -v pkg-config >/dev/null 2>&1 || command -v pkgconf >/dev/null 2>&1; then
		return 0
	fi

	ui_step "Installing the pkgconf build dependency"
	run_privileged pkg install -U -y pkgconf || {
		ui_error "Could not install pkgconf from the configured FreeBSD repositories"
		return 1
	}

	command -v pkg-config >/dev/null 2>&1 || command -v pkgconf >/dev/null 2>&1 || {
		ui_error "pkgconf was installed, but neither pkgconf nor pkg-config is available on PATH"
		return 1
	}
}

patch_freebsd_go_fallback_tags() {
	local source_dir="$1"
	local file expected replacement temp

	# The upstream fallback files currently match FreeBSD as well as other
	# unsupported systems. Exclude FreeBSD now that we provide native files.
	for file in mediactl/service_stub.go cmd/protocol_other.go; do
		case "$file" in
			mediactl/service_stub.go)
				expected='//go:build !linux && !windows && (!darwin || !cgo)'
				replacement='//go:build !linux && !windows && !freebsd && (!darwin || !cgo)'
				;;
			cmd/protocol_other.go)
				expected='//go:build !linux'
				replacement='//go:build !linux && !freebsd'
				;;
		esac
		[[ -f "$source_dir/$file" ]] || {
			ui_error "CLIAMP source is missing fallback file: $file"
			return 1
		}
		temp="$source_dir/$file.dotfiles-tmp"
		if ! awk -v expected="$expected" -v replacement="$replacement" '
			NR == 1 {
				if ($0 != expected) exit 2
				print replacement
				next
			}
			{ print }
		' "$source_dir/$file" > "$temp"; then
			rm -f -- "$temp"
			ui_error "Unexpected CLIAMP build constraint in $file; refusing an unsafe patch"
			return 1
		fi
		mv -f -- "$temp" "$source_dir/$file" || {
			rm -f -- "$temp"
			return 1
		}
	done
}

install_cliamp_freebsd() {
	local version="v2.2.0"
	local install_dir="$HOME/.local/bin"
	local binary="$install_dir/cliamp"
	local build_dir source_dir install_tmp pkg_config

	command -v go >/dev/null 2>&1 || {
		ui_error "Go is required to build CLIAMP on FreeBSD"
		return 1
	}
	command -v git >/dev/null 2>&1 || {
		ui_error "Git is required to fetch CLIAMP source"
		return 1
	}
	ensure_freebsd_pkgconf || return 1
	pkg_config="$(command -v pkg-config || command -v pkgconf)" || return 1

	# The official FreeBSD port depends on alsa-lib and alsa-plugins. The latter
	# supplies the OSS PCM backend that lets CLIAMP's ALSA output use FreeBSD audio.
	local dependency
	for dependency in alsa-lib alsa-plugins flac libogg libvorbis mpg123; do
		if ! pkg info -e "$dependency" >/dev/null 2>&1; then
			ui_step "Installing a missing CLIAMP build dependency"
			run_privileged pkg install -U -y "$dependency" || {
				ui_error "Could not install CLIAMP dependency: $dependency"
				return 1
			}
		fi
	done

	"$pkg_config" --exists alsa || {
		ui_error "ALSA development metadata is unavailable after installing alsa-lib"
		return 1
	}

	build_dir="$(mktemp -d "${TMPDIR:-/tmp}/cliamp-build.XXXXXX")" || return 1
	source_dir="$build_dir/source"
	ui_step "Fetching CLIAMP $version with FreeBSD compatibility patches"
	if ! git clone --quiet --depth 1 --branch "$version" https://github.com/bjarneo/cliamp.git "$source_dir"; then
		rm -rf -- "$build_dir"
		ui_error "Could not fetch CLIAMP $version source"
		return 1
	fi

	# Match the FreeBSD ports tree: reuse Linux's D-Bus integration, but
	# exclude FreeBSD from the upstream generic fallback build constraints.
	local source_file
	for source_file in cmd/protocol mediactl/service; do
		if [[ ! -f "$source_dir/${source_file}_linux.go" ]]; then
			rm -rf -- "$build_dir"
			ui_error "CLIAMP $version is missing expected source: ${source_file}_linux.go"
			return 1
		fi
		sed -e '1s|^//go:build linux$|//go:build freebsd|' \
			"$source_dir/${source_file}_linux.go" > "$source_dir/${source_file}_freebsd.go" || {
			rm -rf -- "$build_dir"
			ui_error "Could not apply the FreeBSD compatibility patch to $source_file"
			return 1
		}
	done
	patch_freebsd_go_fallback_tags "$source_dir" || {
		rm -rf -- "$build_dir"
		return 1
	}

	ui_step "Building CLIAMP $version with Go, CGO, and FreeBSD ALSA support"
	if ! (cd "$source_dir" && \
		export GOTOOLCHAIN=auto CGO_ENABLED=1 CC=cc PKG_CONFIG="$pkg_config" \
		PKG_CONFIG_PATH="/usr/local/libdata/pkgconfig:/usr/local/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}" && \
		go build -trimpath -ldflags="-s -w -X main.version=$version" -o "$build_dir/cliamp" .); then
		rm -rf -- "$build_dir"
		ui_error "CLIAMP FreeBSD source build failed; see the Go compiler output above"
		return 1
	fi

	[[ -x "$build_dir/cliamp" ]] || {
		rm -rf -- "$build_dir"
		ui_error "CLIAMP build completed without creating its executable"
		return 1
	}
	mkdir -p "$install_dir" || {
		rm -rf -- "$build_dir"
		return 1
	}
	install_tmp="$(mktemp "$install_dir/.cliamp.XXXXXX")" || {
		rm -rf -- "$build_dir"
		return 1
	}
	if ! cp "$build_dir/cliamp" "$install_tmp" ||
		! chmod 755 "$install_tmp" ||
		! mv -f "$install_tmp" "$binary"; then
		rm -f -- "$install_tmp"
		rm -rf -- "$build_dir"
		ui_error "Could not install the CLIAMP executable"
		return 1
	fi
	rm -rf -- "$build_dir"

	ui_success "CLIAMP $version installed in $binary"
}

ensure_freebsd_gmake() {
	if [[ "$PLATFORM" != "freebsd" ]] || command -v gmake >/dev/null 2>&1; then
		return 0
	fi

	ui_step "Installing GNU Make for native Neovim extensions"
	run_privileged pkg install -U -y gmake || {
		ui_error "Could not install GNU Make (gmake) from the configured FreeBSD repositories"
		return 1
	}

	command -v gmake >/dev/null 2>&1 || {
		ui_error "GNU Make was installed, but gmake is still unavailable on PATH"
		return 1
	}
}

install_maple_font_freebsd() {
	local temp_dir font_dir expected actual

	if command -v fc-match >/dev/null 2>&1 &&
		fc-match -f '%{family}\n' 'Maple Mono NF CN' | grep -Fq 'Maple Mono NF CN'; then
		ui_success "Maple Mono NF CN already installed"
		return 0
	fi

	temp_dir="$(mktemp -d /tmp/maple-mono.XXXXXX)"
	font_dir="$HOME/.local/share/fonts/MapleMono-NF-CN"
	expected="af913b6322905348b3f50e4397fedc35b3a880db5effcce7969003051dcd3e94"

	[[ -n "$temp_dir" && -d "$temp_dir" ]] || return 1
	ui_step "Downloading Maple Mono NF CN v7.9 (hinted)"
	if ! fetch -o "$temp_dir/MapleMono-NF-CN.zip" "https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF-CN.zip"; then
		rm -rf "$temp_dir"
		ui_error "Could not download Maple Mono NF CN"
		return 1
	fi

	actual="$(sha256 -q "$temp_dir/MapleMono-NF-CN.zip")"
	if [[ "$actual" != "$expected" ]]; then
		rm -rf "$temp_dir"
		ui_error "Maple Mono archive checksum did not match the v7.9 release"
		return 1
	fi

	mkdir -p "$font_dir" || {
		rm -rf "$temp_dir"
		return 1
	}
	mkdir "$temp_dir/extracted" || {
		rm -rf "$temp_dir"
		return 1
	}
	if ! unzip -q "$temp_dir/MapleMono-NF-CN.zip" -d "$temp_dir/extracted"; then
		rm -rf "$temp_dir"
		return 1
	fi

	find "$temp_dir/extracted" -type f \( -iname '*.ttf' -o -iname '*.otf' \) -exec cp -f {} "$font_dir/" \;
	if ! find "$font_dir" -type f \( -iname '*.ttf' -o -iname '*.otf' \) | grep -q .; then
		rm -rf "$temp_dir"
		ui_error "No font files were found in the Maple Mono archive"
		return 1
	fi

	fc-cache -f "$font_dir" || ui_warn "Could not refresh the font cache; run fc-cache -f manually"
	rm -rf "$temp_dir"
	INSTALL_FONT_INSTALLED=1
	ui_success "Maple Mono NF CN v7.9 installed for this user"
}

freebsd_has_amd_gpu() {
	command -v pciconf >/dev/null 2>&1 || return 1
	pciconf -lv 2>/dev/null | awk '
		/^[^[:space:]].*class=0x030000/ { display=1; next }
		/^[^[:space:]]/ { display=0 }
		display && /vendor = .*Advanced Micro Devices/ { found=1 }
		END { exit !found }
	'
}

install_freebsd_gpu_support() {
	[[ "$PLATFORM" == "freebsd" ]] || return 0
	if ! freebsd_has_amd_gpu; then
		ui_info "No AMD display controller detected; skipping AMD-specific driver packages"
		return 0
	fi

	local -a missing_packages=()
	local package
	for package in "${FREEBSD_AMD_PACKAGES[@]}"; do
		if pkg info -e "$package" >/dev/null 2>&1; then
			ui_success "AMD graphics package already installed: $package"
		else
			missing_packages+=("$package")
		fi
	done

	if (("${#missing_packages[@]}" > 0)); then
		ui_step "Installing AMD Xorg driver and GPU firmware"
		run_privileged pkg install -U -y "${missing_packages[@]}" || {
			ui_error "Could not install the AMD graphics driver and firmware packages"
			return 1
		}
	fi

	for package in "${FREEBSD_AMD_PACKAGES[@]}"; do
		if pkg info -e "$package" >/dev/null 2>&1; then
			ui_success "Verified AMD graphics package: $package"
		else
			ui_error "AMD graphics package is still missing: $package"
			return 1
		fi
	done
}

install_freebsd_packages() {
	ui_step "Refreshing the pkg repository catalogue"
	run_privileged pkg update || return 1
	ui_success "FreeBSD repository catalogue refreshed"

	local -a available_packages=()
	local -a packages_to_check=()
	local -a installed_packages=()
	local package
	local package_failures=0

	for package in "${FREEBSD_PACKAGES[@]}"; do
		local search_result
		if ! search_result="$(pkg search -U -S name -e "$package" 2>&1)"; then
			ui_warn "Could not query the FreeBSD repository for package: $package"
			package_failures=1
			continue
		fi
		if [[ -n "${search_result//[[:space:]]/}" ]]; then
			available_packages+=("$package")
		else
			ui_error "Required package is unavailable in the configured FreeBSD repositories: $package"
			package_failures=1
		fi
	done

	if (("${#available_packages[@]}" == 0)); then
		ui_error "No requested FreeBSD packages were found in the configured repositories"
		return 1
	fi

	# Ask pkg which manifest entries are already installed. pkg itself handles
	# dependency resolution; do not second-guess its dry-run output or filter
	# dependencies such as linux_base-rl9 out of the installation plan.
	for package in "${available_packages[@]}"; do
		if pkg info -e "$package" >/dev/null 2>&1; then
			installed_packages+=("$package")
		else
			packages_to_check+=("$package")
		fi
	done

	if (("${#installed_packages[@]}" > 0)); then
		ui_step "Checking for updates to ${#installed_packages[@]} installed FreeBSD packages"
		run_privileged pkg upgrade -U -y "${installed_packages[@]}" || {
			ui_error "Could not update the requested installed FreeBSD packages"
			return 1
		}
		ui_success "Installed FreeBSD packages checked and updated"
	fi

	if (("${#packages_to_check[@]}" > 0)); then
		ui_step "Installing ${#packages_to_check[@]} missing FreeBSD packages"
		# Install the complete missing set in one pkg transaction so pkg can
		# resolve dependencies and conflicts using its own solver.
		if ! run_privileged pkg install -U -y "${packages_to_check[@]}"; then
			ui_warn "Batch package installation did not complete; retrying remaining packages individually"
		else
			ui_success "Missing FreeBSD packages installed"
		fi
	fi

	# Verify the installed database, not the pkg command's exit status. If the
	# batch was partial or failed, retry each package that is still missing.
	for package in "${available_packages[@]}"; do
		if pkg info -e "$package" >/dev/null 2>&1; then
			continue
		fi

		ui_step "Retrying a package that is still missing"
		if ! run_privileged pkg install -U -y "$package"; then
			ui_error "Could not install required FreeBSD package: $package"
			package_failures=1
			continue
		fi

		if ! pkg info -e "$package" >/dev/null 2>&1; then
			ui_error "pkg completed without registering the required package: $package"
			package_failures=1
		fi
	done


	if ((package_failures)); then
		ui_error "FreeBSD setup did not complete successfully"
		return 1
	fi

	ui_success "FreeBSD package set reconciled"
	return 0
}
