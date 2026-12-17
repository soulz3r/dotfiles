#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

while IFS= read -r path; do
	case "$path" in
		core|core.*|*.core|*.core.*)
			fail "core dump is tracked: $path"
			;;
	esac
done < <(git ls-files)

for sample in core core.1234 rofi.core app.core.1234; do
	git check-ignore -q -- "$sample" || fail "core dump pattern is not ignored: $sample"
done

printf 'PASS repository contains no tracked core dumps and ignores future dumps\n'
