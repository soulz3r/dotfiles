# Launcher

A terminal-first application launcher and file Explorer integrated into this
dotfiles repository. The implementation lives in `config/launcher/`.

It composes existing tools:

- **Kitty**: one persistent managed OS window and private remote-control socket.
- **fzf**: persistent application selection interface.
- **Yazi**: persistent file navigation interface in its own Kitty tab.
- **Hyprland**: optional keybindings, floating geometry, focus, and popup launch
  integration.

## Keybindings

| Key | Action |
| --- | --- |
| `SUPER + SPACE` | Show/hide the application launcher |
| `SUPER + E` | Show/hide the file Explorer |
| `Enter` | Launch selected application normally and hide the launcher |
| `Shift + Enter` | Launch selected application in a centered 900×600 floating popup |

Both keybindings control the same Kitty OS window. Switching interfaces changes
the active Kitty tab; it does not create another Kitty process or destroy the
other interface.

## Lifecycle

The first invocation starts one managed Kitty instance with the application
launcher tab and keeps that tab alive.

- Press `SUPER + SPACE` while the app launcher is visible to hide the entire
  Kitty window. Press it again to restore it.
- Press `SUPER + E` to switch to the Explorer tab. If it does not exist yet,
  it is created inside the same OS window.
- Press the shortcut for the currently visible interface again to hide the
  window. Press either shortcut while hidden to show the requested tab.
- `Enter` launches the selected desktop entry through `gtk-launch`, hides the
  shared Kitty window, and returns to fzf in the background.
- Kitty translates `Shift + Enter` into `Alt + Enter` with its `send_key`
  action. fzf's `--expect=alt-enter` reports which key accepted the selection;
  the launcher routes that selection through the Hyprland popup adapter.
  Ordinary `Enter` remains the normal `gtk-launch` path. No marker file,
  synthetic Enter, or remote-control socket handoff is involved.
- Zen uses its `--private-window` option; Nautilus uses `--new-window`.
  Other applications use their normal desktop entry.
- The popup adapter snapshots existing Hyprland clients, waits for the newly
  created client, then explicitly focuses, floats, resizes, and centers that
  client. This also handles applications that forward launch requests to an
  already-running process, where exec-time PID rules alone are unreliable.
- The launcher remains visible behind the popup, and fzf stays ready for
  another selection.
- Pressing `q` in Yazi ends that Yazi tab only. The next Explorer toggle
  checks Kitty's live tab list and recreates the tab if it is missing.
- Closing the managed Kitty window ends the whole session. The next keybinding
  starts a clean one.

The controller serializes requests with `flock`. Kitty remote control is
enabled only on the managed instance with `socket-only`; no global Kitty
setting is changed. Kitty's live tab list is authoritative for tab existence.
The state file records the last requested interface and visibility. Runtime
state and locks stay outside the repository.

## File opening

- Directories: Yazi navigation.
- Text and source: Neovim in the same Kitty tab; Yazi resumes on exit.
- PDF, HTML, and SVG: optional Zen private-window opener, with popup geometry
  applied to the newly created Hyprland client.
- Images: Kitty `icat` in the same terminal; any key returns to Yazi.
- Other files: Yazi's normal opener behavior.

Set `LAUNCHER_BROWSER` to override the Zen executable. The default is
`/opt/zen-browser-bin/zen-bin` when present, otherwise `zen-browser`.

## Dependencies

Core: Bash 5, Kitty/`kitten`, fzf, Yazi, `flock` (util-linux), `jq`,
and `gtk-launch` (GTK 3).

The optional Hyprland adapter requires Hyprland and the dotfiles' `hl` Lua
API. The shared floating popup helper requires `hyprctl` and `jq`; both the
Zen file opener and application popup reuse it. Zen Browser is required only
for the private browser opener. Neovim is the default text editor. Kitty's
`kitten icat` provides image preview.

## Configuration

- Kitty loads `~/.config/kitty/kitty.conf` first, then layers
  `config/launcher/kitty.conf` on top for launcher-only tab styling and the
  Shift+Enter translation. Fonts, palettes, shaders, and other global settings
  come from the main config and are not duplicated.
- Launcher window geometry and appearance are supplied by `launcherctl`
  through Kitty command-line `--override` options.
- fzf options: `config/launcher/config/fzf/theme.sh`, loaded only by this
  launcher.
- Yazi: `config/launcher/yazi/` through `YAZI_CONFIG_HOME`.
- Runtime state: `$XDG_RUNTIME_DIR/launcher`.
- Logs: `$XDG_STATE_HOME/launcher` (or `~/.local/state`).

No global fzf or Yazi configuration is modified.

## Development

Run checks with:

```bash
bash config/launcher/tests/run.sh
```
