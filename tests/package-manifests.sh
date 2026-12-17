#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/packages"
[[ ! ${ARCH_PACKAGES+x} ]] || { echo "FAIL sourcing package module has side effects" >&2; exit 1; }
INSTALL_PROFILE=desktop INSTALL_COMPOSITOR=hyprland
load_package_selection

check_unique() {
	local label="$1" package
	shift
	local -A seen=()
	for package in "$@"; do
		[[ -n "$package" ]] || { printf 'FAIL empty package in %s\n' "$label" >&2; return 1; }
		[[ "$package" =~ ^[A-Za-z0-9_.+:-]+$ ]] || {
			printf 'FAIL invalid package token in %s: %s\n' "$label" "$package" >&2
			return 1
		}
		if [[ -n "${seen[$package]:-}" ]]; then
			printf 'FAIL duplicate package in %s: %s\n' "$label" "$package" >&2
			return 1
		fi
		seen["$package"]=1
	done
	printf 'PASS %s manifest (%s packages)\n' "$label" "$#"
}

check_unique "Arch official" "${ARCH_PACKAGES[@]}"
check_unique "Arch AUR" "${AUR_PACKAGES[@]}"
check_unique "FreeBSD" "${FREEBSD_PACKAGES[@]}"
check_unique "FreeBSD AMD" "${FREEBSD_AMD_PACKAGES[@]}"
check_unique "Termux" "${TERMUX_PACKAGES[@]}"

# Arch desktop profiles must be mutually exclusive.
INSTALL_PROFILE=desktop INSTALL_COMPOSITOR=hyprland
load_package_selection
[[ " ${ARCH_PACKAGES[*]} " == *" hyprland "* ]]
[[ " ${ARCH_PACKAGES[*]} " != *" i3-wm "* ]]
[[ " ${ARCH_DOTS[*]} " == *"/hypr "* ]]
INSTALL_COMPOSITOR=i3
load_package_selection
[[ " ${ARCH_PACKAGES[*]} " == *" i3-wm "* ]]
[[ " ${ARCH_PACKAGES[*]} " != *" hyprland "* ]]
[[ " ${ARCH_DOTS[*]} " != *"/hypr "* && " ${ARCH_DOTS[*]} " != *"/waybar "* ]]
echo "PASS Arch package manifests and desktop config targets follow compositor selection"

for manifest in "$ROOT"/packages/*/*.txt; do
	[[ -s "$manifest" ]] || { printf 'FAIL empty manifest: %s\n' "$manifest" >&2; exit 1; }
	while IFS= read -r line || [[ -n "$line" ]]; do
		line="${line%%#*}"
		line="${line//[[:space:]]/}"
		[[ -z "$line" || "$line" =~ ^[A-Za-z0-9_.+:-]+$ ]] || {
			printf 'FAIL manifest contains non-data syntax: %s: %s\n' "$manifest" "$line" >&2
			exit 1
		}
	done < "$manifest"
done

echo "PASS package manifests are data-only and valid"
