#!/usr/bin/env python3
"""Apply the dotfiles Hackerman palette to Dawn v0.1.3 source."""

from pathlib import Path
import sys


def replace_once(path: Path, old: str, new: str) -> None:
    source = path.read_text(encoding="utf-8")
    count = source.count(old)
    if count != 1:
        raise SystemExit(
            f"{path}: expected one match for a theme fragment, found {count}; "
            "the upstream source changed, so refusing a partial patch"
        )
    path.write_text(source.replace(old, new, 1), encoding="utf-8")


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: apply-hackerman.py DAWN_SOURCE_DIR")

    root = Path(sys.argv[1])
    theme = root / "src/dawn_theme.c"
    markdown = root / "src/dawn_md.c"

    if not theme.is_file() or not markdown.is_file():
        raise SystemExit(f"{root}: not a Dawn source tree")

    theme_replacements = [
        ("static const DawnColor DARK_BG = { 22, 22, 26 }; //!< Deep charcoal background",
         "static const DawnColor DARK_BG = { 11, 12, 22 }; //!< Hackerman navy"),
        ("static const DawnColor DARK_FG = { 210, 205, 195 }; //!< Warm white text",
         "static const DawnColor DARK_FG = { 221, 247, 255 }; //!< Icy foreground"),
        ("static const DawnColor DARK_DIM = { 90, 85, 80 }; //!< Muted annotations",
         "static const DawnColor DARK_DIM = { 106, 110, 149 }; //!< Muted lavender"),
        ("static const DawnColor DARK_ACCENT = { 200, 175, 130 }; //!< Golden accent",
         "static const DawnColor DARK_ACCENT = { 130, 251, 156 }; //!< Phosphor green"),
        ("static const DawnColor DARK_SELECT = { 60, 55, 45 }; //!< Subtle highlight",
         "static const DawnColor DARK_SELECT = { 31, 37, 58 }; //!< Navy selection"),
        ("static const DawnColor DARK_AI_BG = { 28, 28, 32 }; //!< Slightly lighter panel",
         "static const DawnColor DARK_AI_BG = { 21, 24, 40 }; //!< Raised navy panel"),
        ("static const DawnColor DARK_BORDER = { 50, 48, 45 }; //!< Soft borders",
         "static const DawnColor DARK_BORDER = { 45, 52, 80 }; //!< Muted blue border"),
        ("static const DawnColor DARK_CODE_BG = { 30, 30, 34 }; //!< Code block background",
         "static const DawnColor DARK_CODE_BG = { 21, 24, 40 }; //!< Code block background"),
        ("static const DawnColor DARK_MODAL_BG = { 35, 35, 40 }; //!< Modal popup background",
         "static const DawnColor DARK_MODAL_BG = { 21, 24, 40 }; //!< Modal popup background"),
    ]

    markdown_replacements = [
        ("set_fg((DawnColor) { 0xFF, 0x66, 0x66 }); // Bright red (fallback)",
         "set_fg((DawnColor) { 0x85, 0xFF, 0x9D }); // Hackerman bright green"),
        ("set_fg((DawnColor) { 0xFF, 0x99, 0x33 }); // Orange (fallback)",
         "set_fg((DawnColor) { 0x50, 0xF7, 0xD4 }); // Hackerman teal"),
        ("set_fg((DawnColor) { 0xFF, 0xCC, 0x00 }); // Yellow (fallback)",
         "set_fg((DawnColor) { 0x82, 0x9D, 0xD4 }); // Hackerman blue"),
        ("set_fg((DawnColor) { 0xA0, 0xE0, 0x40 }); // Lime green (fallback)",
         "set_fg((DawnColor) { 0x4F, 0xE8, 0x8F }); // Hackerman green"),
        ("set_fg((DawnColor) { 0x40, 0xD0, 0xD0 }); // Cyan (fallback)",
         "set_fg((DawnColor) { 0x7C, 0xF8, 0xF7 }); // Hackerman cyan"),
        ("set_fg((DawnColor) { 0x70, 0xA0, 0xE0 }); // Light blue (fallback)",
         "set_fg((DawnColor) { 0x86, 0xA7, 0xDF }); // Hackerman periwinkle"),
        ("set_bg((DawnColor) { 0xFF, 0xFF, 0x66 }); // Yellow background",
         "set_bg((DawnColor) { 0x1F, 0x25, 0x3A }); // Hackerman selection"),
        ("set_fg((DawnColor) { 0x30, 0x30, 0x30 }); // Dark gray text",
         "set_fg((DawnColor) { 0xDD, 0xF7, 0xFF }); // Hackerman foreground"),
        ("set_bg((DawnColor) { 0x3A, 0x3A, 0x3A }); // Slightly lighter than dark bg",
         "set_bg((DawnColor) { 0x15, 0x18, 0x28 }); // Hackerman raised navy"),
        ("set_fg((DawnColor) { 0xE0, 0x6C, 0x75 }); // Reddish/pink for inline code",
         "set_fg((DawnColor) { 0x82, 0xFB, 0x9C }); // Hackerman phosphor green"),
        ("set_fg((DawnColor) { 0xFF, 0xFF, 0xFF }); // Pure white for bold in dark mode",
         "set_fg((DawnColor) { 0xDD, 0xF7, 0xFF }); // Hackerman foreground"),
    ]

    for old, new in theme_replacements:
        replace_once(theme, old, new)
    for old, new in markdown_replacements:
        replace_once(markdown, old, new)

    print("Applied Hackerman palette to Dawn dark theme.")


if __name__ == "__main__":
    main()
