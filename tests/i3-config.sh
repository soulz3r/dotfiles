#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

config="config/i3/config"

grep -Fq 'exec_always --no-startup-id xset r rate 200 75' "$config" || {
    printf 'FAIL i3 keyboard repeat rate startup command is missing\\n' >&2
    exit 1
}

# Keep i3's native numeric workspace labels while retaining the MinMax colors.
for number in {1..10}; do
    grep -Fq "set \\$ws$number \"$number\"" "$config" || {
        printf 'FAIL workspace $number must use its native numeric label\\n' >&2
        exit 1
    }
done
grep -Fq 'strip_workspace_numbers no' "$config" || {
    printf 'FAIL i3bar must not strip native workspace numbers\\n' >&2
    exit 1
}
grep -Fq 'focused_workspace  $background  $background  $bright' "$config" || {
    printf 'FAIL MinMax focused workspace colors changed\\n' >&2
    exit 1
}
grep -Fq 'workspace_buttons yes' "$config" || {
    printf 'FAIL native i3 workspace buttons are disabled\\n' >&2
    exit 1
}
grep -Fq 'order += "tztime local"' config/i3/i3status.conf || {
    printf 'FAIL clock must remain the rightmost status item\\n' >&2
    exit 1
}
sh -n config/i3/xinitrc || fail "Xinit startup script syntax"
[[ -f "$config" ]] || { printf 'FAIL missing i3 config\n' >&2; exit 1; }

# Every workspace variable must be defined before the first binding/assignment
# that expands it. i3 config variables are parsed in file order.
python3 - "$config" <<'PY'
import re
import sys
from pathlib import Path

lines = Path(sys.argv[1]).read_text().splitlines()
defined = set()
for number, line in enumerate(lines, 1):
    match = re.match(r"\s*set\s+(\$\w+)\s+", line)
    if match:
        defined.add(match.group(1))
    if re.match(r"\s*(bindsym|assign|for_window)\b", line):
        for variable in re.findall(r"\$ws\d+", line):
            if variable not in defined:
                raise SystemExit(f"FAIL {variable} is used before definition at {number}")
PY

while IFS= read -r script; do
    [[ -f "config/i3/scripts/$script" ]] || {
        printf 'FAIL i3 references missing helper: %s\n' "$script" >&2
        exit 1
    }
    sh -n "config/i3/scripts/$script" || {
        printf 'FAIL shell syntax in i3 helper: %s\n' "$script" >&2
        exit 1
    }
done < <(grep -oE 'scripts/[A-Za-z0-9._-]+' "$config" | sort -u | sed 's|^scripts/||')

while IFS= read -r script; do
    sh -n "$script" || {
        printf 'FAIL shell syntax: %s\n' "$script" >&2
        exit 1
    }
done < <(find config/i3/scripts -type f -print)

if command -v i3 >/dev/null 2>&1; then
    i3 -C -c "$ROOT/$config" || {
        printf 'FAIL i3 parser rejected %s\n' "$config" >&2
        exit 1
    }
    printf 'PASS i3 parser validation\n'
else
    printf 'SKIP i3 parser validation (i3 is not installed)\n'
fi

printf 'PASS i3 workspace ordering and helper references\n'
