---
name: dotfiles
description: Modify or review this user's dotfiles, shell configuration, Hyprland, Kitty, Neovim, Yazi, btop, Termux setup, installers, or symlink workflows. Use when working in the dotfiles repository.
---

# Dotfiles Workflow

1. Inspect the current branch, working tree, relevant configuration, installer flow, and tests before editing.
2. Preserve platform boundaries: Arch desktop features must not leak into Termux; shared CLI configuration should remain portable.
3. Keep applications independent. Optional integrations must not become hidden hard dependencies.
4. Follow existing naming, formatting, keybinding, and theme conventions. Avoid unrelated aesthetic or structural rewrites.
5. Treat symlink installation as a data-preservation operation: never replace a whole application state directory when only selected managed files need linking.
6. Preserve unmanaged user files and runtime state. Ask before replacing conflicts and make repeat runs idempotent.
7. Add or update tests for installer behavior, platform manifests, and configuration validity.
8. Validate shell syntax and run the repository's documented checks when possible.
9. Put cross-shell CLI integrations under `config/tools/<tool>`. Use `shared.sh` for Bash/Zsh behavior, plus `bash.sh`, `zsh.zsh`, and `fish*.fish` adapters where needed. Keep native application files under that tool's `config/` subdirectory.
10. Load central adapters through the shell entry points and link the shared tree to `~/.config/dotfiles/tools`. Keep Fish-only workflows under `config/fish/tools`.
11. Link native tool files individually when possible; do not replace an entire XDG directory to manage one config file.
12. Keep FreeBSD, Arch, and Termux in sync through the package manifests and platform-specific link branches. Zsh uses the platform system `zshenv` to select `~/.config/zsh`.
13. Do not change the main branch unless explicitly asked; work on the requested feature branch.
