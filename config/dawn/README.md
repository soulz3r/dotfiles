# Dawn · Hackerman

Dawn currently exposes only its built-in \`light\` and \`dark\` themes. Its dark
palette is compiled into the application, so a normal \`settings.json\` cannot
define arbitrary colors.

This directory carries a small, version-pinned source customization for the
Dawn dark theme. It reuses the canonical Hackerman palette from
\`config/theme/hackerman/colors.toml\` and leaves Dawn's light theme unchanged.

## Build

The helper builds upstream Dawn \`v0.1.3\` with the Hackerman colors and installs
the resulting executable to \`~/.local/bin/dawn\`. It does not remove or
overwrite the AUR package's \`/usr/bin/dawn\` binary.

From the dotfiles repository root:

\`\`\`bash
bash config/dawn/build-hackerman.sh
\`\`\`

Build requirements: Git, CMake, Make, Python 3, a C23-capable compiler, and
the Dawn build dependencies (including libcurl).

Make sure \`~/.local/bin\` appears before \`/usr/bin\` in \`PATH\`. Then start Dawn
in dark mode:

\`\`\`bash
command -v dawn
dawn -t dark
\`\`\`

Dawn's code-block syntax highlighting uses ANSI colors, so it follows the
Hackerman ANSI palette already configured in Kitty. The patch also recolors
Dawn's interface, headings, inline code, selection, and modal surfaces.

## Updating Dawn

The patch is intentionally pinned to \`v0.1.3\`. When changing the
upstream version, update the tag in \`build-hackerman.sh\` and verify every
source replacement in \`apply-hackerman.py\`. The patcher aborts if an expected
source fragment is missing or ambiguous, rather than producing a half-themed
build.
