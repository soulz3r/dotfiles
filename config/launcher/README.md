# Launcher

A terminal-first application launcher and file Explorer integrated into this
dotfiles repository. The implementation lives in `config/launcher/`.

It composes existing tools:

- **Kitty**: one persistent managed OS window and private remote-control socket.
- **fzf**: persistent application selection interface.
- **Yazi**: persistent file navigation interface in its own Kitty tab.
- **CLI apps**: registered through one helper and launched in dedicated Kitty tabs.
- **Hyprland**: optional keybindings, floating geometry, focus, and popup launch
  integration.

## Keybindings

| Key | Action |
| --- | --- |
| Tap `SUPER` | Show/hide the normal application launcher |
| `SUPER + SPACE` | Show/hide Pop Launcher |
| `SUPER + E` | Show/hide the file Explorer |
| `SUPER + M` | Show/hide CLIamp |
| `Enter` in Launcher | Launch normally and hide the Kitty window |
| `Enter` in Pop Launcher | Launch the selected GUI app in a centered floating window |

All launcher interfaces share one managed Kitty OS window and remote-control
socket. Each interface has its own persistent Kitty tab. Switching interfaces
focuses the requested tab without starting another Kitty process.

## Lifecycle

The first invocation starts one managed Kitty instance with the requested
interface tab and keeps it alive.

- Tap `SUPER` to toggle the normal Launcher. It lists visible desktop
  applications and launches selections through `gtk-launch`.
- Press `SUPER + SPACE` to toggle Pop Launcher. It uses the same fzf theme and
  layout, but its Kitty tab is titled `Pop Launcher` and it filters out
  desktop entries marked `Terminal=true`.
- Pop Launcher sends every selected desktop ID through the Hyprland popup
  adapter. The adapter uses Hyprland's Lua `hl.dsp.exec_cmd` dispatcher,
  snapshots existing clients, and applies floating geometry to the newly
  created client by its address. This also handles apps such as Zen that
  forward a new-window request to an already-running process.
  Zen uses `--new-window --private-window`; Nautilus uses `--new-window`;
  other apps use `gtk-launch` with their desktop IDs.
- Both launchers remain open and ready for another selection after a popup
  launches. The two interfaces are separate Kitty tabs in the same OS window.
- Press `SUPER + E` to switch to the Explorer tab. If it does not exist yet,
  it is created inside the same OS window.
- Press `SUPER + M` to switch to the CLIamp tab. CLIamp runs directly in that
  tab; toggling the shortcut again hides the shared window without terminating
  playback. If the tab was closed, the next toggle recreates it.
- Register additional terminal programs in `integrations/hyprland/init.lua`
  with `launch_cli(name, flags, keybind, description, title)`. Each gets an
  independent tab and visibility state.
- Press the shortcut for the currently visible interface again to hide the
  window. Press another interface shortcut while hidden to show that tab.
- Pressing `q` in Yazi ends that Yazi tab only. The next Explorer toggle
  checks Kitty's live tab list and recreates it if it is missing.
- Closing the managed Kitty window ends the whole session. The next keybinding
  starts a clean one.

The controller serializes requests with `flock`. Kitty remote control is
enabled only on the managed instance with `socket-only`; no global Kitty
setting is changed. Kitty's live tab list is authoritative for tab existence.
The state file records the last requested interface and visibility. Runtime
state and locks stay outside the repository.

## File opening

- Directories: Yazi navigation.
- Text and source: Neovim in its own centered floating Kitty window. Yazi
  remains available in the Explorer tab.
- PDF: Zen in a centered floating private window.
- Images: Kitty `icat` in its own centered floating Kitty window. Press any
  key in the viewer to close it.
- Other files: Yazi's normal opener behavior.

The Neovim and image openers use the same Hyprland popup helper as Zen. It
snapshots existing clients, launches the requested command through Hyprland's
Lua dispatcher, then focuses the newly created client by address and applies
floating geometry. The helper does not depend on process IDs.

Set `LAUNCHER_BROWSER` to override the Zen executable. The default is
`/opt/zen-browser-bin/zen-bin` when present, otherwise `zen-browser`.

## Dependencies

Core: Bash 5, Kitty/ `kitten`, fzf, Yazi, registered CLI programs, `flock` (util-linux), `jq`,
and `gtk-launch` (GTK 3).

The optional Hyprland adapter requires Hyprland and the dotfiles' `hl` Lua
API. The shared floating popup helper requires `hyprctl` and `jq`; Zen,
Neovim, and image openers reuse it. Zen Browser is required only for the
private browser opener. Kitty's `kitten icat` provides image viewing.

## Configuration

- Kitty loads `~/.config/kitty/kitty.conf` first, then layers
  `config/launcher/kitty.conf` on top for launcher-only key and tab styling.
  Fonts, palettes, shaders, and other global settings come from the main config
  and are not duplicated. Kitty pane borders are disabled in the color
  palettes.
- The shared launcher Kitty window is centered at **610 × 310** by the
  `launcher-session` window rule in
  `integrations/hyprland/init.lua`. Launcher, Pop Launcher, Yazi, and CLIamp
  all use this same window geometry because they are tabs in one persistent
  Kitty session. The terminal font size is unchanged.
- fzf options and the Hackerman palette:
  `config/launcher/config/fzf/theme.sh`, loaded only by this launcher.
- Yazi's private configuration, including its Hackerman theme:
  `config/launcher/yazi/`, selected through `YAZI_CONFIG_HOME`.
- Runtime state: `$XDG_RUNTIME_DIR/launcher`.
- Logs: `$XDG_STATE_HOME/launcher` (or `~/.local/state`).

No global fzf or Yazi configuration is modified.

## Development

Run checks with:

```bash
bash config/launcher/tests/run.sh
```
