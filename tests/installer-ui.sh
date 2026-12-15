#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "\${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/utils/ui"
NO_COLOR=1
export NO_COLOR
ui_init
output="$(ui_banner; ui_heading "Environment diagnostics"; ui_kv "Platform" "FreeBSD"; ui_stage 1 2 "Package installation"; ui_step "Checking package catalogue"; ui_success "Package installation completed"; ui_warn "Example recoverable warning"; ui_error "Example test error" 2>&1)"
for expected in "MINMAX  /  DOTFILES" "Environment diagnostics" "Platform" "Package installation" "Checking package catalogue" "completed" "warning" "error"; do
	printf '%s\n' "$output" | grep -Fq "$expected" || { printf 'FAIL installer UI output is missing: %s\n' "$expected" >&2; exit 1; }
done
if printf '%s\n' "$output" | grep -q "$(printf '\033')"; then echo "FAIL NO_COLOR must suppress ANSI escape sequences" >&2; exit 1; fi
if [[ "$UI_INTERACTIVE" -ne 0 ]]; then echo "FAIL UI test unexpectedly entered interactive mode" >&2; exit 1; fi
ui_shutdown
echo "PASS centered installer output and plain-message fallback"
