#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEMP_DIR"' EXIT

mkdir -p "$TEMP_DIR/bin"
cat > "$TEMP_DIR/bin/fastfetch" <<'SH'
#!/bin/sh
[ "$*" = "--pipe true --logo none --key-width 0" ] || exit 91
cat <<'INFO'
soulz3r@nome
────────────────────────
OS  FreeBSD 15.1-RELEASE-p8 amd64
Kernel  FreeBSD 15.1-RELEASE-p8
Uptime  49 mins
Packages  745 (pkg)
Shell  zsh 5.9.2
Terminal  kitty 0.51.1
Display  1366x768 @ 60Hz
CPU  AMD Ryzen 7 5700X
GPU  AMD Radeon RX 580 2048
RAM  5144 MiB / 16258 MiB (32%)
Colors  ████████████
INFO
SH
cat > "$TEMP_DIR/bin/tput" <<'SH'
#!/bin/sh
[ "$1" = cols ] || exit 1
printf '80\n'
SH
chmod +x "$TEMP_DIR/bin/fastfetch" "$TEMP_DIR/bin/tput"

# Use a UTF-8 locale so AWK measures the logo in terminal cells.
export LC_CTYPE=C.UTF-8
export PATH="$TEMP_DIR/bin:$PATH"
source "$ROOT/config/tools/fastfetch/shared.sh"
fastfetch > "$TEMP_DIR/output"

python3 - "$TEMP_DIR/output" <<'PY'
import re
import sys
from pathlib import Path

ansi = re.compile(r"\x1b\[[0-9;]*m")
raw = Path(sys.argv[1]).read_text()
visible = ansi.sub("", raw)
if "\x1b" in visible:
    raise SystemExit("Fastfetch renderer emitted a terminal control sequence other than color")

lines = visible.splitlines()
nonempty = [line for line in lines if line]
if len(nonempty) != 19:
    raise SystemExit(f"Expected 6 logo and 12 information lines, got {len(nonempty)}")

logo = nonempty[:6]
info = nonempty[6:]
logo_indents = {len(line) - len(line.lstrip(" ")) for line in logo}
info_indents = {len(line) - len(line.lstrip(" ")) for line in info}
if len(logo_indents) != 1:
    raise SystemExit(f"Logo lines do not share one left edge: {sorted(logo_indents)}")
if len(info_indents) != 1:
    raise SystemExit(f"Information lines do not share one left edge: {sorted(info_indents)}")

logo_left = next(iter(logo_indents))
info_left = next(iter(info_indents))
logo_width = max(len(line) - logo_left for line in logo)
info_width = max(len(line) - info_left for line in info)
block_width = max(logo_width, info_width)
expected_left = (80 - block_width) // 2
if info_left != expected_left:
    raise SystemExit(f"Information block is not centered: expected {expected_left}, got {info_left}")
if logo_left != info_left + (block_width - logo_width) // 2:
    raise SystemExit("Logo is not centered over the information block")

module_lines = [line[info_left:] for line in info if re.match(r"^\\S+ +", line)]
value_columns = set()
for line in module_lines:
    match = re.match(r"^(\\S+)( +)", line)
    value_columns.add(len(match.group(1)) + len(match.group(2)))
if len(value_columns) != 1:
    raise SystemExit(f"Module values are not aligned: {sorted(value_columns)}")

print("PASS Fastfetch logo and information share one centered layout")
print("PASS Fastfetch module keys and values remain aligned")
print("PASS Fastfetch output contains only intentional SGR color sequences")
PY

sh -n "$ROOT/config/tools/fastfetch/shared.sh"
awk -f "$ROOT/config/tools/fastfetch/render.awk" /dev/null >/dev/null
