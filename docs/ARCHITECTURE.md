# Architecture

This repository is a set of portable user configurations plus a small installer.
It is not a general-purpose package manager or a system provisioning framework.

## Entry point and modules

- `install` owns argument parsing, platform dispatch, stage ordering, and the final run report.
- `utils/common` contains small platform-neutral helpers and platform detection.
- `utils/packages` loads package data from `packages/<platform>/*.txt`. It keeps the historical Bash arrays as an interface for existing installers and tests; package names themselves are not executable shell code.
- `installers/common.sh` contains cross-platform installation operations.
- `installers/arch.sh` and `installers/freebsd.sh` contain platform-specific installation operations.
- `utils/installs` is a compatibility loader. New installer functions belong in a focused module, not in that loader.
- `linkers/helpers.sh`, `shells.sh`, `tools.sh`, `desktop.sh`, `editors.sh`, and `main.sh` divide linking by responsibility.
- `utils/symlinks` is a compatibility loader. New linker functions belong in the focused modules.
- `utils/ui` is an optional presentation layer. Installation functions must work when it falls back to plain output.
- `assets/` and small application-specific visual assets may remain tracked when they are required for offline startup. Avoid adding large binaries; assets above 500 KiB need a documented reason, and larger optional assets should use a versioned download with a checksum or Git LFS.

## Package manifest rules

- One package name per line.
- Blank lines and lines beginning with `#` are ignored.
- Keep platform-specific packages in their platform directory.
- Keep optional AUR packages in `packages/arch/aur.txt`.
- Split package data by purpose (core, desktop, development, media).
- Do not use `source`, `eval`, or shell syntax to load package manifests.
- The current default Arch install includes both the i3 and Hyprland package groups. The files are separated for readability, not yet exposed as profile-selection flags.

## Installation behavior

- Each stage must be safe to re-run and must verify the resulting state rather than trusting a successful command exit alone.
- A stage returns zero only when its requested work is satisfied.
- Optional source builds are explicit operations where practical; they must be version-pinned and explain their dependencies.
- Linking must preserve existing unmanaged user files and report backups/skips.
- Non-interactive output is a first-class interface. No operation may require the TUI to be present.
- The dashboard is temporary presentation only. The terminal is restored on exit, then the installer prints a durable summary and recent output. Full run logs live under `$XDG_STATE_HOME/dotfiles/logs` (default: `~/.local/state/dotfiles/logs`).

## UI rules

- Respect `NO_COLOR`; never emit color escapes when it is set.
- Never hide a failure behind a successful stage summary.
- Confirmation text must describe the exact action being approved.
- Password input must be handled by the privilege helper and never written to logs.
- Restore terminal modes, cursor visibility, and the alternate screen on normal exit and catchable signals.
- Always print the final report after leaving the alternate screen so the result remains visible in scrollback.

## Configuration layout

- `config/<application>` contains the application-native configuration.
- Shared shell integrations belong under `config/tools/<tool>`; shell-specific adapters stay with their shell.
- Keep platform differences explicit (for example, `config/nvim` and `config/nvim-termux`) and factor genuinely shared behavior instead of silently copying divergent implementations.
- Put user-facing setup notes next to complex application configurations and keep platform support claims in `PLATFORMS.md`.

## Tests

Run `bash tests/check.sh` on Linux and FreeBSD. Platform-specific smoke tests mock package managers where possible. Tests should verify behavior and invariants, not freeze private implementation details such as exact source-file line counts.
