#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/packages"

missing=0
for package in "${FREEBSD_PACKAGES[@]}" "${FREEBSD_AMD_PACKAGES[@]}"; do
	result="$(pkg search -U -S name -e "$package" 2>&1)" || {
		printf 'FAIL repository query for %s: %s\n' "$package" "$result" >&2
		missing=1
		continue
	}
	if [[ -z "${result//[[:space:]]/}" ]]; then
		printf 'FAIL package unavailable in configured FreeBSD repositories: %s\n' "$package" >&2
		missing=1
	else
		printf 'PASS FreeBSD package available: %s\n' "$package"
	fi
done

exit "$missing"
