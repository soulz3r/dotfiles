#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_HOME="$(mktemp -d)"
trap 'rm -rf -- "$TEST_HOME"' EXIT

export HOME="$TEST_HOME"
export XDG_CONFIG_HOME="relative/config"
export XDG_CACHE_HOME="relative/cache"
export XDG_DATA_HOME="relative/data"
export XDG_STATE_HOME="relative/state"

sh -c '
	. "$1"
	[ "$XDG_CONFIG_HOME" = "$HOME/.config" ]
	[ "$XDG_CACHE_HOME" = "$HOME/.cache" ]
	[ "$XDG_DATA_HOME" = "$HOME/.local/share" ]
	[ "$XDG_STATE_HOME" = "$HOME/.local/state" ]
' sh "$ROOT/config/tools/environment/shared.sh"

if command -v fish >/dev/null 2>&1; then
	fish --no-config -c '
		source $argv[1]
		test "$XDG_CONFIG_HOME" = "$HOME/.config"
		and test "$XDG_CACHE_HOME" = "$HOME/.cache"
		and test "$XDG_DATA_HOME" = "$HOME/.local/share"
		and test "$XDG_STATE_HOME" = "$HOME/.local/state"
	' "$ROOT/config/tools/environment/fish.fish"
	fish --no-config -c '
		source $argv[1]
		test "$XDG_CONFIG_HOME" = "$HOME/.config"
	' "$ROOT/config/fish/conf.d/tools.fish"
fi

if command -v zsh >/dev/null 2>&1; then
	zsh -f -c '
		source "$1"
		[[ "$XDG_CONFIG_HOME" == "$HOME/.config" ]]
		[[ "$XDG_CACHE_HOME" == "$HOME/.cache" ]]
		[[ "$XDG_DATA_HOME" == "$HOME/.local/share" ]]
		[[ "$XDG_STATE_HOME" == "$HOME/.local/state" ]]
	' zsh "$ROOT/config/zsh/.zshenv"
	zsh -f -c '
		source "$1"
		[[ "$XDG_CONFIG_HOME" == "$HOME/.config" ]]
	' zsh "$ROOT/config/zsh/system.zshenv"
fi

bash --noprofile --rcfile "$ROOT/config/bash/bashrc" -ic 	'[[ "$XDG_CONFIG_HOME" == "$HOME/.config" ]]' >/dev/null 2>&1

echo "PASS POSIX, Bash, Zsh, and Fish reject relative XDG directory values"
