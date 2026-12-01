#!/usr/bin/env python3
"""Launch XDG desktop entries dynamically, using Kitty for Terminal=true apps."""
from __future__ import annotations
import configparser
import os
import re
import shlex
import sys
from pathlib import Path

def fail(message: str) -> None:
    print(f"desktop-launch: {message}", file=sys.stderr)
    raise SystemExit(1)

def find_desktop_file(desktop_id: str) -> Path:
    if not re.fullmatch(r"[A-Za-z0-9_.-]+", desktop_id):
        fail(f"invalid desktop ID: {desktop_id}")
    data_home = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    data_dirs = [data_home]
    data_dirs.extend(Path(p) for p in os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":") if p)
    for data_dir in data_dirs:
        applications = data_dir / "applications"
        if applications.is_dir():
            for candidate in applications.rglob("*.desktop"):
                relative_id = str(candidate.relative_to(applications)).replace(os.sep, "-")
                if relative_id == f"{desktop_id}.desktop":
                    return candidate
    fail(f"desktop entry not found: {desktop_id}")
    raise AssertionError("unreachable")

def desktop_command(entry: configparser.SectionProxy, desktop_file: Path) -> list[str]:
    raw = entry.get("Exec", "").strip()
    if not raw:
        fail(f"{desktop_file} has no Exec command")
    try:
        words = shlex.split(raw, posix=True)
    except ValueError as error:
        fail(f"invalid Exec field in {desktop_file}: {error}")
    result: list[str] = []
    icon = entry.get("Icon", "")
    name = entry.get("Name", desktop_file.stem)
    for word in words:
        if word == "%i":
            if icon:
                result.extend(["--icon", icon])
            continue
        word = re.sub(r"%(?:f|F|u|U|d|D|n|N|v|m)", "", word)
        word = word.replace("%%", "\0")
        word = word.replace("%c", name).replace("%k", str(desktop_file))
        word = word.replace("\0", "%")
        if re.search(r"%(?:[A-Za-z])", word):
            fail(f"unsupported field code in Exec for {desktop_file}: {word}")
        if word:
            result.append(word)
    if not result or not result[0]:
        fail(f"empty Exec command in {desktop_file}")
    return result

def main() -> None:
    if len(sys.argv) != 3 or sys.argv[1] not in {"normal", "popup"}:
        fail("usage: desktop-launch.py {normal|popup} DESKTOP_ID")
    mode, desktop_id = sys.argv[1:]
    desktop_file = find_desktop_file(desktop_id)
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.optionxform = str
    try:
        parser.read(desktop_file, encoding="utf-8")
        entry = parser["Desktop Entry"]
    except (OSError, KeyError, configparser.Error) as error:
        fail(f"cannot read {desktop_file}: {error}")
    if entry.get("Terminal", "false").lower() == "true":
        command = desktop_command(entry, desktop_file)
        working_dir = entry.get("Path", "").strip()
        if working_dir:
            os.chdir(working_dir)
        kitty_command = [
            "kitty", f"--title={entry.get('Name', desktop_id)}",
            f"--class=launcher-desktop-{desktop_id}", "--", *command,
        ]
        if mode == "popup":
            wrapper = os.environ.get("LAUNCHER_OPEN_POPUP") or str(
                Path(__file__).resolve().parent.parent / "integrations/hyprland/open-popup.sh"
            )
            os.execvp("bash", ["bash", wrapper, *kitty_command])
        os.execvp("kitty", kitty_command)
    if mode == "popup":
        wrapper = os.environ.get("LAUNCHER_OPEN_APP_POPUP") or str(
            Path(__file__).resolve().parent.parent / "integrations/hyprland/open-app-popup.sh"
        )
        os.execvp("bash", ["bash", wrapper, desktop_id])
    os.execvp("gtk-launch", ["gtk-launch", desktop_id])

if __name__ == "__main__":
    main()
