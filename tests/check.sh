#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$BASH_SOURCE")/.." && pwd)"
cd "$ROOT"

pass() { printf 'PASS %s\n' "$*"; }
fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

for script in install debug; do
	bash -n "$script" || fail "Bash syntax: $script"
done

for dir in config/bash utils config/launcher/bin config/launcher/lib config/hypr/scripts; do
	while IFS= read -r -d '' script; do
		bash -n "$script" || fail "Bash syntax: $script"
	done < <(find "$dir" -type f ! -name '*.py' -print0)
done

while IFS= read -r -d '' script; do
	bash -n "$script" || fail "Bash syntax: $script"
done < <(find config/launcher/integrations/hyprland -type f -name '*.sh' -print0)

if [[ -d config/herdr/plugins ]]; then
	while IFS= read -r -d '' script; do
		bash -n "$script" || fail "Bash syntax: $script"
	done < <(find config/herdr/plugins -type f -name '*.sh' -print0)
fi
pass "Bash syntax"

bash -n config/pipeplay/config.sh || fail "Bash syntax: config/pipeplay/config.sh"

python3 -c 'import ast, pathlib; ast.parse(pathlib.Path("config/launcher/bin/desktop-launch.py").read_text())' || fail "Python syntax: desktop-launch.py"
pass "Python syntax"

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

for required in hyprlock; do
	found=0
	for package in "${ARCH_PACKAGES[@]}"; do
		[[ "$package" == "$required" ]] && found=1
	done
	((found == 1)) || fail "Arch package list is missing: $required"
done

for required in bash fish oh-my-posh less termux-api fastfetch fzf chafa imagemagick neovim; do
	found=0
	for package in "${TERMUX_PACKAGES[@]}"; do
		[[ "$package" == "$required" ]] && found=1
	done
	((found == 1)) || fail "Termux package list is missing: $required"
done
pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if "boxtube" in launcher_apps:
    raise SystemExit("Removed BoxTube launcher entry is still configured")
if (root / "config/boxtube").exists():
    raise SystemExit("Removed BoxTube configuration directory still exists")
if (root / "config/launcher/bin/toggle-boxtube").exists():
    raise SystemExit("Removed BoxTube launcher wrapper still exists")
pipeplay_app = launcher_apps.get("pipeplay")
if not pipeplay_app or pipeplay_app.get("key") != "SUPER + Y":
    raise SystemExit("PipePlay launcher entry or Super+Y binding is missing")
if pipeplay_app.get("command") != ["$XDG_DATA_HOME/pipeplay/pipeplay"]:
    raise SystemExit("PipePlay launcher command does not use the XDG install path")
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
herdr_config = tomllib.loads((root / "config/herdr/config.toml").read_text())
herdr_commands = herdr_config.get("keys", {}).get("command", [])
if any(command.get("key") == "prefix+m" for command in herdr_commands):
    raise SystemExit("Removed FEV keybinding is still configured")

if any(command.get("key") == "prefix+shift+m" for command in herdr_commands):
    raise SystemExit("Removed Codex Markdown keybinding is still configured")
if (root / "config/herdr/plugins/codex-markdown").exists():
    raise SystemExit("Removed Codex Markdown plugin directory still exists")

registry_path = root / "config/herdr/plugins.json"
if registry_path.is_file():
    registry = json.loads(registry_path.read_text())
    if any(plugin.get("plugin_id") == "codex-live-md" for plugin in registry):
        raise SystemExit("Obsolete codex-live-md plugin remains in the Herdr registry")

legacy_paths = (
    root / "config/herdr/bin/codex-md",
    root / "config/herdr/bin/test_codex_md.py",
    root / "config/herdr/plugins/codex-live-md",
    root / "config/herdr/plugins/config/codex-live-md",
)
for path in legacy_paths:
    if path.exists():
        raise SystemExit(f"Obsolete Codex Markdown experiment remains: {path}")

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



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"
