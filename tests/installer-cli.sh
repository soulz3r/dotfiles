#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/ui"
source "$ROOT/lib/installer/commands.sh"

parse_installer_args full --yes --verbose --force --profile terminal
[[ "$INSTALL_COMMAND" == full && "$INSTALL_YES" == 1 && "$INSTALL_VERBOSE" == 1 && "$INSTALL_QUIET" == 0 && "$INSTALL_FORCE" == 1 ]]
[[ "$INSTALL_PROFILE" == terminal ]]
parse_installer_args full --yes --quiet --profile terminal
[[ "$INSTALL_QUIET" == 1 ]]
[[ "$INSTALL_PROFILE" == terminal ]]
source "$ROOT/utils/packages"
terminal_count="${#ARCH_PACKAGES[@]}"
[[ "${#AUR_PACKAGES[@]}" == 0 ]]
parse_installer_args full --profile minimal
source "$ROOT/utils/packages"
minimal_count="${#ARCH_PACKAGES[@]}"
((minimal_count < terminal_count))
[[ "${#ARCH_DOTS[@]}" == 2 ]]
parse_installer_args link --component shells --ask
[[ "$INSTALL_COMMAND" == link && "$INSTALL_COMPONENT" == shells && "$INSTALL_ASK" == 1 ]]
parse_installer_args --deja
[[ "$INSTALL_COMMAND" == --deja && "${#INSTALL_OPTIONAL[@]}" == 0 ]]
parse_installer_args full --deja
[[ "$INSTALL_COMMAND" == full && "${INSTALL_OPTIONAL[0]}" == --deja ]]
if parse_installer_args full --force --ask; then
	echo "FAIL conflicting overwrite flags were accepted" >&2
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
