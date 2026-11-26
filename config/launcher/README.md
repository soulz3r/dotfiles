# Launcher

A terminal-first application launcher and file Explorer integrated into this
dotfiles repository. The implementation lives in `config/launcher/`; it is
not a separate repository or installer project at this stage.

It composes existing tools:

- **fzf**: application selection.
- **Kitty**: dedicated terminal windows and persistent Explorer visibility.
- **Yazi**: file navigation and previews.
- **Hyprland**: optional keybindings, floating geometry, focus, and Zen private
  browser opener.

## Keybindings

| Key | Action |
| --- | --- |
| `SUPER + SPACE` | Toggle application launcher |
| `SUPER + E` | Hide or restore Explorer |

The Hyprland adapter is loaded from the main Hyprland Lua configuration.
Without it, the command-line entrypoints can be run directly from a terminal.

## Lifecycle

### Application launcher

Each invocation starts a dedicated Kitty process and a fresh fzf session.
Escape closes it; Enter launches the selected desktop entry through
`gtk-launch` and the launcher exits. Toggling it while open closes only its
own Kitty instance.

### Explorer

Explorer is persistent. The first invocation starts one Kitty process running
Yazi with the project-owned configuration. Subsequent invocations hide or show
that exact Kitty OS window through a private Kitty remote-control socket.
Hiding does not terminate Kitty or Yazi, preserving the current directory,
tabs, and selection. Press `q` inside Yazi to end the session.

Sockets and locks live under `$XDG_RUNTIME_DIR/launcher`, outside the
repository. Remote control is enabled only for the managed Kitty instance with
`socket-only`.

## File opening

- Directories: Yazi navigation.
- Text and source: Neovim in the same Kitty window; Yazi resumes on exit.
- PDF, HTML, and SVG: optional Hyprland Zen private-window opener.
- Images: Kitty `icat` in the same terminal; any key returns to Yazi.
- Other files: Yazi's normal opener behavior.

The Zen opener requires Zen Browser, Hyprland, `hyprctl`, and `jq`. Set
`LAUNCHER_BROWSER` to override the browser executable. The default is
`zen-browser`.

## Dependencies

Core: Bash 5, Kitty/`kitten`, fzf, Yazi, `flock` (util-linux), and
`gtk-launch` (GTK 3).

Optional Hyprland integration: Hyprland and the dotfiles' `hl` Lua API,
`hyprctl`, `jq`, and Zen Browser for the private opener. Neovim is the
default text editor. Kitty's `kitten icat` provides image preview.

## Configuration isolation

- fzf options: `config/launcher/config/fzf/theme.sh`, loaded only by this launcher.
- Yazi: `config/launcher/yazi/` through `YAZI_CONFIG_HOME`.
- Runtime state: `$XDG_RUNTIME_DIR/launcher`.
- Browser profile: `$XDG_DATA_HOME/launcher/zen-private` (or
  `~/.local/share`).
- Logs: `$XDG_STATE_HOME/launcher` (or `~/.local/state`).

No global fzf or Yazi configuration is modified.

## Development

Run checks with:

```bash
bash config/launcher/tests/run.sh
```

The tests do not require a running compositor. Persistent hide/show still
requires a manual integration test in the user's Kitty/Wayland session.
See [ARCHITECTURE.md](ARCHITECTURE.md) for design boundaries and lifecycle.
