#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$BASH_SOURCE")/.." && pwd)"
cd "$ROOT"

pass() { printf 'PASS %s\n' "$*"; }
fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

for script in install debug; do
	bash -n "$script" || fail "Bash syntax: $script"
done

for dir in config/bash utils config/launcher/bin config/launcher/lib config/launcher/tests config/hypr/scripts; do
	while IFS= read -r -d '' script; do
		bash -n "$script" || fail "Bash syntax: $script"
	done < <(find "$dir" -type f -print0)
done

while IFS= read -r -d '' script; do
	bash -n "$script" || fail "Bash syntax: $script"
done < <(find config/launcher/integrations/hyprland -type f -name '*.sh' -print0)

while IFS= read -r -d '' script; do
	bash -n "$script" || fail "Bash syntax: $script"
done < <(find config/herdr/plugins -type f -name '*.sh' -print0)
pass "Bash syntax"

if command -v fish >/dev/null 2>&1; then
	while IFS= read -r -d '' script; do
		fish --no-execute "$script" || fail "Fish syntax: $script"
	done < <(find config/fish -type f -name '*.fish' -print0)
	pass "Fish syntax"
else
	printf 'SKIP Fish syntax (fish is not installed)\n'
fi

PROJECT_ROOT="$ROOT"
source "$ROOT/utils/packages"

for dot in "${ARCH_DOTS[@]}" "${TERMUX_DOTS[@]}"; do
	[[ -d "$dot" ]] || fail "Missing dotfile source: $dot"
done

for required in bash fish git nvim; do
	found=0
	for dot in "${TERMUX_DOTS[@]}"; do
		[[ "$dot" == "$CONFIG_DIR/$required" ]] && found=1
	done
	((found == 1)) || fail "Termux is missing shared config: $required"
done

for required in bash fish oh-my-posh less termux-api fastfetch fzf chafa imagemagick neovim; do
	found=0
	for package in "${TERMUX_PACKAGES[@]}"; do
		[[ "$package" == "$required" ]] && found=1
	done
	((found == 1)) || fail "Termux package list is missing: $required"
done
found=0
for package in "${ARCH_PACKAGES[@]}"; do
	[[ "$package" == "python-rich" ]] && found=1
done
((found == 1)) || fail "Arch package list is missing python-rich"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
herdr_config = tomllib.loads((root / "config/herdr/config.toml").read_text())
herdr_commands = herdr_config.get("keys", {}).get("command", [])
fev_binding = next(
    (
        command for command in herdr_commands
        if command.get("key") == "prefix+m"
    ),
    None,
)
if fev_binding is None:
    raise SystemExit("Herdr FEV keybinding is missing")
if fev_binding.get("type") != "plugin_action":
    raise SystemExit("Herdr FEV keybinding must invoke a plugin action")
if fev_binding.get("command") != "file-editor-viewer.open":
    raise SystemExit("Herdr FEV keybinding targets the wrong action")

live_binding = next(
    (
        command for command in herdr_commands
        if command.get("key") == "prefix+shift+m"
    ),
    None,
)
if live_binding is None or live_binding.get("type") != "plugin_action":
    raise SystemExit("Herdr live Codex Markdown keybinding is missing")
if live_binding.get("command") != "codex-live-md.open":
    raise SystemExit("Herdr live Codex Markdown keybinding targets the wrong action")

plugin_root = root / "config/herdr/plugins/codex-live-md"
plugin_manifest = tomllib.loads((plugin_root / "herdr-plugin.toml").read_text())
if plugin_manifest.get("id") != "codex-live-md":
    raise SystemExit("Codex Live Markdown plugin id is incorrect")
if not (plugin_root / "viewer.py").is_file():
    raise SystemExit("Codex Live Markdown viewer is missing")
if not (plugin_root / "open.sh").is_file():
    raise SystemExit("Codex Live Markdown launcher is missing")

herdr_keys = herdr_config.get("keys", {})
expected_herdr_keys = {
    "prefix": "ctrl+space",
    "workspace_picker": "prefix+w",
    "copy_mode": "prefix+[",
    "navigate_pane_left": "h",
    "navigate_pane_down": "j",
    "navigate_pane_up": "k",
    "navigate_pane_right": "l",
    "split_vertical": "prefix+v",
    "split_horizontal": "prefix+minus",
    "next_tab": "prefix+n",
    "previous_tab": "prefix+p",
}
for key, expected in expected_herdr_keys.items():
    actual = herdr_keys.get(key)
    if actual != expected:
        raise SystemExit(
            f"Herdr Vim keymap mismatch: {key}={actual!r}, expected {expected!r}"
        )
palette = tomllib.loads((root / "config/theme/hackerman/colors.toml").read_text())
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "accent",
    "color0": "background",
    "color1": "red",
    "color2": "green",
    "color3": "yellow",
    "color4": "blue",
    "color5": "magenta",
    "color6": "cyan",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright_green",
    "color11": "bright_yellow",
    "color12": "bright_blue",
    "color13": "bright_magenta",
    "color14": "bright_cyan",
    "color15": "bright_foreground",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/fastfetch/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "chafa":
    raise SystemExit("Termux Fastfetch must use the Chafa logo backend")
if not logo.get("source") or not (root / "config/fastfetch/logo-ez.gif").is_file():
    raise SystemExit("Termux Fastfetch logo source is missing")
if "chafa" not in logo:
    raise SystemExit("Termux Fastfetch Chafa options are missing")

print("PASS Termux palette matches canonical Hackerman TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"

python3 -m unittest discover -s config/herdr/plugins/codex-live-md -p 'test_*.py' || fail "Codex Live Markdown tests"
pass "Codex Live Markdown parser tests"
