#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/ui"
source "$ROOT/lib/installer/commands.sh"

parse_installer_args full --yes --verbose --force --profile terminal
[[ "$INSTALL_COMMAND" == full && "$INSTALL_YES" == 1 && "$INSTALL_VERBOSE" == 1 && "$INSTALL_QUIET" == 0 && "$INSTALL_FORCE" == 1 ]]
UI_INTERACTIVE=0 UI_YES=1 UI_MODE=PLAN
ui_confirm "default yes" yes
UI_MODE=PLAN
if ui_confirm "default no" no; then
	echo "FAIL --yes must not override a default-no confirmation" >&2
	exit 1
fi
[[ "$INSTALL_PROFILE" == terminal ]]
parse_installer_args link --component codex
[[ "$INSTALL_COMMAND" == link && "$INSTALL_COMPONENT" == codex ]]
parse_installer_args full --profile desktop --compositor i3
[[ "$INSTALL_COMPOSITOR" == i3 && "$INSTALL_PROFILE" == desktop ]]
PLATFORM=termux
if parse_installer_args full --yt-dlp; then
	echo "FAIL unsupported Termux yt-dlp stage was accepted" >&2
	exit 1
fi
if parse_installer_args status --deja; then
	echo "FAIL optional mutation was accepted with read-only status" >&2
	exit 1
fi
PLATFORM=arch
parse_installer_args full --gpp0-wakeup
[[ "${INSTALL_OPTIONAL[0]}" == --gpp0-wakeup ]]
PLATFORM=freebsd
INSTALL_COMPOSITOR=i3
parse_installer_args full --profile desktop
[[ "$INSTALL_COMPOSITOR" == i3 ]]
INSTALL_COMPOSITOR=hyprland
if parse_installer_args full --profile desktop; then
	echo "FAIL unsupported FreeBSD Hyprland profile was accepted" >&2
	exit 1
fi
PLATFORM=
source "$ROOT/utils/packages"
INSTALL_PROFILE=desktop INSTALL_COMPOSITOR=hyprland
load_package_selection
[[ " ${ARCH_PACKAGES[*]} " == *" hyprland "* && " ${ARCH_PACKAGES[*]} " != *" i3-wm "* ]]
INSTALL_COMPOSITOR=i3
load_package_selection
[[ " ${ARCH_PACKAGES[*]} " == *" i3-wm "* && " ${ARCH_PACKAGES[*]} " != *" hyprland "* ]]
source "$ROOT/lib/installer/main.sh"
ui_stage_plan() { TEST_STAGE_NAMES=("$@"); }
PLATFORM=arch
INSTALL_OPTIONAL=(--deja --fonts)
installer_ui_stage_plan Packages Configurations Neovim
[[ "$INSTALL_STAGE_TOTAL" == 5 && "${TEST_STAGE_NAMES[3]}" == "Optional Deja source build" && "${TEST_STAGE_NAMES[4]}" == "Optional font package" ]]
help_output="$(show_help)"
[[ "$help_output" == *"--compositor i3|hyprland"* && "$help_output" == *"Unmanaged files are preserved"* && "$help_output" == *"deja       Build and install Deja from source."* ]]
full_help="$(show_help full)"
[[ "$full_help" == *"package reconciliation"* ]]
parse_installer_args full --yes --quiet --profile terminal
[[ "$INSTALL_QUIET" == 1 ]]
[[ "$INSTALL_PROFILE" == terminal ]]
INSTALL_PROFILE=terminal INSTALL_COMPOSITOR=hyprland
load_package_selection
terminal_count="${#ARCH_PACKAGES[@]}"
[[ "${#AUR_PACKAGES[@]}" == 0 ]]
parse_installer_args full --profile minimal
load_package_selection
minimal_count="${#ARCH_PACKAGES[@]}"
((minimal_count < terminal_count))
[[ "${#ARCH_DOTS[@]}" == 2 ]]
UI_INTERACTIVE=1
parse_installer_args link --component shells --ask
[[ "$INSTALL_COMMAND" == link && "$INSTALL_COMPONENT" == shells && "$INSTALL_ASK" == 1 ]]
UI_INTERACTIVE=0
parse_installer_args --deja
[[ "$INSTALL_COMMAND" == --deja && "${#INSTALL_OPTIONAL[@]}" == 0 ]]
parse_installer_args deja
[[ "$INSTALL_COMMAND" == --deja && "${#INSTALL_OPTIONAL[@]}" == 0 ]]
parse_installer_args cliamp
[[ "$INSTALL_COMMAND" == --cliamp && "${#INSTALL_OPTIONAL[@]}" == 0 ]]
parse_installer_args full --deja
[[ "$INSTALL_COMMAND" == full && "${INSTALL_OPTIONAL[0]}" == --deja ]]
if parse_installer_args full --force --ask; then
	echo "FAIL conflicting overwrite flags were accepted" >&2
	exit 1
fi
UI_INTERACTIVE=0
if parse_installer_args link --ask; then
	echo "FAIL noninteractive --ask was accepted" >&2
	exit 1
fi
if parse_installer_args full --yes --ask; then
	echo "FAIL --yes and --ask were accepted together" >&2
	exit 1
fi
if parse_installer_args full --verbose --quiet; then
	echo "FAIL conflicting output flags were accepted" >&2
	exit 1
fi
echo "PASS installer command parsing, profiles, optional stages, and overwrite modes"
