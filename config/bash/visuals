#!/usr/bin/env bash

# Terminal pager and man-page visuals.
# Colors are read from the active terminal palette through terminfo,
# so Kitty's Minmax Phosphor ANSI colors remain the single source of truth.

export PAGER="${PAGER:-less -R}"
export MANPAGER="${MANPAGER:-less -R}"
export LESS="${LESS:--R}"
export GROFF_NO_SGR=1

if command -v tput >/dev/null 2>&1 &&
	[[ -n "${TERM:-}" && "$TERM" != dumb ]] &&
	tput setaf 2 >/dev/null 2>&1; then

	_less_reset="$(tput sgr0)"

	# Bold headings and emphasized text: Minmax green.
	export LESS_TERMCAP_md="$(tput bold)$(tput setaf 2)"
	export LESS_TERMCAP_mb="$(tput bold)$(tput setaf 2)"

	# Underlined terms and arguments: Minmax amber.
	export LESS_TERMCAP_us="$(tput smul)$(tput setaf 3)"
	export LESS_TERMCAP_ue="$_less_reset"

	# Standout text / less prompt: dark text on green.
	export LESS_TERMCAP_so="$(tput bold)$(tput setaf 0)$(tput setab 2)"
	export LESS_TERMCAP_se="$_less_reset"

	# Italic text: Minmax muted green, when supported by terminfo/less.
	export LESS_TERMCAP_ZN="$(tput sitm 2>/dev/null)$(tput setaf 4)"
	export LESS_TERMCAP_ZV="$(tput ritm 2>/dev/null)$_less_reset"

	# Other text attributes.
	export LESS_TERMCAP_mr="$(tput rev)"
	export LESS_TERMCAP_mh="$(tput dim)"

	# Reset formatting after styled regions.
	export LESS_TERMCAP_me="$_less_reset"

	unset _less_reset
fi
