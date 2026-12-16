# Codex configuration

Portable Codex CLI configuration shared by Arch Linux, FreeBSD, and Termux.

## Managed files

- `config.toml`: shared defaults for approvals, workspace sandboxing, reasoning effort, and environment filtering.
- `AGENTS.md`: global working agreements, implementation permissions, Git safety, and C23/terminal-tool development preferences.
- `rules/default.rules`: confirmation rules for potentially destructive commands.
- `skills/`: reusable C development, terminal-tool, and dotfiles workflows.

The installer links only these managed files into the active `CODEX_HOME` (default: `~/.codex`) and links skills into `~/.agents/skills`. It does not replace either directory.

The shared defaults use `approval_policy = "on-request"` and `sandbox_mode = "workspace-write"`. Codex starts with project inspection as the default, but a clear request to implement, fix, configure, or update something authorizes focused changes inside the requested workspace. Operations outside the workspace, destructive actions, package installation, and Git operations such as committing or pushing still require the user's explicit request.

## Private state

Never put authentication, provider credentials, session transcripts, history, logs, caches, databases, or machine-specific paths in this directory. Codex's `auth.json`, sessions, history, logs, and caches belong in its local home and are not tracked here. The repository `.gitignore` also excludes common accidental copies of those files.

MCP server credentials, provider endpoints, and per-device overrides should be configured locally, not committed as shared defaults.

## Link the configuration

The dotfiles installer manages Codex configuration only; it does not install or update the Codex CLI runtime.

Run the normal configuration linker:

```sh
./install link
```

For a focused Codex-only setup, use its dedicated component:

```sh
./install link --component codex
```

The tools component also includes Codex alongside the other shared CLI tool configurations:

```sh
./install link --component tools
```

The linker preserves unrelated files under `CODEX_HOME`, its `rules/` directory, and `~/.agents/skills`. If a managed destination already exists and differs, it asks before replacing it. Declining keeps the local file and continues.

If you use a non-default Codex home, set an absolute `CODEX_HOME` before running the linker. Authentication and other private runtime state remain in that home and are never linked from the repository.

Install the Codex CLI separately using its current official installation instructions. The dotfiles installer does not install it or assume that the CLI runtime is supported on every Android/Termux device.

After changing global instructions or configuration, start a new Codex session so the settings are reloaded.
