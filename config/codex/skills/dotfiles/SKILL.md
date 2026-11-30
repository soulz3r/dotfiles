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
9. Do not change the main branch unless explicitly asked; work on the requested feature branch.
