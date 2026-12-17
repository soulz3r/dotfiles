# Architecture

This repository is a portable dotfiles collection with a small, auditable installer. It is not a general-purpose system provisioning framework.

## Entry point and modules

- `install` is a thin bootstrap: it loads compatibility façades and delegates to the installer application.
- `lib/installer/commands.sh` parses commands and flags. `main.sh` owns the session flow and stage order. `stages.sh` captures output, records outcomes, and provides failure recovery. `report.sh` renders plans and summaries. `diagnostics.sh` performs read-only checks.
- `utils/common` contains platform detection and safe overwrite policy.
- `utils/packages` defines manifest-loading and profile-selection functions. Sourcing it has no package-selection side effects; the installer selects a profile after parsing CLI options.
- `packages/<platform>/` stores package data. Package names are never evaluated as shell code.
- `installers/common.sh`, `arch.sh`, and `freebsd.sh` own package and optional source-build operations.
- `linkers/` contains focused shell, editor, desktop, and tool linking functions. `utils/installs` and `utils/symlinks` are intentionally retained compatibility loaders for existing maintenance scripts and tests; they do not duplicate implementation logic.
- `ui/` contains the presentation layer: `app.sh` is the façade and validates the MENU, ADVANCED, PLAN, CONFIRM, RUNNING, FAILED, and SUMMARY transitions. Header, theme, terminal detection, status, progress, prompt, menu, plan, failure recovery, and summary rendering live in separate modules. `utils/ui` remains a compatibility loader.
- `docs/` records architecture and platform support. `tests/` covers behavior and platform-specific regressions.

## Command contract

The primary commands are `full`, `packages`, `link`, `repair`, and `status`. Optional actions also have explicit command forms: `deja`, `cliamp`, `fonts`, `yt-dlp`, and `gpp0-wakeup`. Their flag forms remain available for composing optional stages with `full`. The CLI is authoritative; the interactive numbered menu selects the same commands.

Mutating commands print a plan before confirmation. Non-interactive sessions require `--yes`; `--dry-run` never mutates. `--force` and `--ask` control replacement of unmanaged destinations. `--verbose` displays captured stage output; normal mode keeps it in the run log. `--quiet` suppresses routine progress.

Profiles are `minimal`, `terminal`, and `desktop`. They select package manifests and linked configuration targets. On Arch, `desktop` selects exactly one compositor with `--compositor i3|hyprland` (Hyprland by default); FreeBSD desktop remains i3. Optional builds and system workarounds are separate: `--deja`, `--cliamp`, `--fonts`, `--yt-dlp`, and the Arch-only `--gpp0-wakeup` action.

## Execution and failure model

- Installer functions return non-zero when requested work is not satisfied.
- Each stage's stdout and stderr are captured. The complete run log is written to the absolute path `$XDG_STATE_HOME/dotfiles/logs/install-*.log`, defaulting to `~/.local/state/dotfiles/logs/`.
- Interactive failure recovery offers retry, skip, the last 30 log lines on demand, pager access, or abort. Non-interactive failures return a non-zero status and preserve the log.
- Stage outcomes are owned by the installer core. UI modules format messages and prompts; they do not own package or linker state.
- Privilege escalation uses ordinary `sudo` or `doas`. No custom password UI, alternate screen, cursor hiding, or raw terminal mode is used.
- The final report is printed in normal scrollback and includes counts, elapsed time, actionable next steps, and the persistent log path.

## Package manifest rules

- One package name per line; blank lines and comments are ignored.
- Keep platform-specific packages in their platform directory.
- Split package data by purpose (core, desktop, development, media, optional).
- Do not use `source`, `eval`, or shell syntax to load package manifests.
- Optional source builds and fonts must not silently become prerequisites of the base setup.

## Linking rules

- Linking is idempotent.
- Already-linked targets are reported as already linked.
- Unmanaged destinations are preserved by default. `--force` replaces them after preserving a backup; `--ask` requests one batch confirmation for unmanaged destinations.
- Platform and profile differences are explicit.

## UI rules

- The interface is line-oriented and works without a TTY.
- Respect `NO_COLOR`; the current renderer intentionally uses plain text.
- `TERM=dumb`, redirected output, narrow terminals, and non-UTF-8 locales must remain usable.
- Numbered menus use normal line input. No mouse, full-screen redraw, cursor hiding, or raw mode is required.
- Confirmation prompts state the exact action being approved. `--ask` caches one decision for the remaining unmanaged destinations in that linking run.
- The installer never intercepts the sudo/doas password prompt. The interactive menu explains that unmanaged destinations are preserved and exposes the supported desktop choice.

## Tests

Run `bash tests/check.sh` on Linux and FreeBSD. Platform smoke tests should mock package managers where practical. Tests should verify behavior and invariants, not freeze private implementation details.
