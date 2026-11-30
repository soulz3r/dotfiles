# Codex configuration

Portable Codex CLI configuration shared by Arch Linux and Termux.

## Managed files

- `config.toml`: shared defaults for approvals, sandboxing, reasoning effort, and environment filtering.
- `AGENTS.md`: global working agreements and C23/terminal-tool development preferences.
- `rules/default.rules`: confirmation rules for destructive commands.
- `skills/`: reusable C development, terminal-tool, and dotfiles workflows.

The installer links only these managed files into the active `CODEX_HOME` (default: `~/.codex`) and links skills into `~/.agents/skills`. It does not replace either directory.

## Private state

Never put authentication, provider credentials, session transcripts, history, logs, caches, databases, or machine-specific paths in this directory. Codex's `auth.json`, sessions, history, logs, and caches belong in its local home and are not tracked here. The repository `.gitignore` also excludes common accidental copies of those files.

MCP server credentials, provider endpoints, and per-device overrides should be configured locally, not committed as shared defaults.

## Install and update

Run the repository linker:

```sh
./install l
```

The linker preserves unrelated files under `CODEX_HOME`, its `rules/` directory, and `~/.agents/skills`. If a managed destination already exists and differs, it asks before replacing it. Declining keeps the local file and continues.

Install the Codex CLI separately using its current official installation instructions. The dotfiles installer manages configuration only; it does not assume that the CLI runtime is supported on every Android/Termux device.

After changing global instructions or configuration, start a new Codex session so the settings are reloaded.
