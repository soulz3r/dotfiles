#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "$(dirname -- "$0")")/.." && pwd)"
work_dir="$(mktemp -d /tmp/dawn-hackerman.XXXXXX)"
trap 'rm -rf -- "$work_dir"' EXIT

for command in git make cmake python3 install; do
	if ! command -v "$command" >/dev/null 2>&1; then
		printf 'Missing build dependency: %s\n' "$command" >&2
		exit 1
	fi
done

printf '%s\n' 'Cloning Dawn v0.1.3...'
git clone --quiet --recursive --depth 1 --branch v0.1.3 \
	https://github.com/andrewmd5/dawn.git "$work_dir/dawn"

printf '%s\n' 'Applying the dotfiles Hackerman palette...'
python3 "$repo_root/config/dawn/apply-hackerman.py" "$work_dir/dawn"

printf '%s\n' 'Building Dawn...'
make -s -C "$work_dir/dawn" release

install -Dm755 "$work_dir/dawn/build/dawn" "$HOME/.local/bin/dawn"

printf '\nInstalled Hackerman Dawn to %s\n' "$HOME/.local/bin/dawn"
printf '%s\n' 'Launch it with: dawn -t dark'
printf '%s\n' 'Check command precedence with: command -v dawn'
