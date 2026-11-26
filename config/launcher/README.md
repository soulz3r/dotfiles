# Launcher

A terminal-first application launcher and file Explorer integrated into this
dotfiles repository. The implementation lives in `config/launcher/`.

It composes existing tools:

- **Kitty**: one persistent managed OS window and private remote-control socket
  for Launcher, Pop Launcher, and Yazi.
- **fzf**: persistent application selection interface.
- **Yazi**: persistent file navigation interface in its own Kitty tab.
- **Hyprland**: keybindings, floating geometry, focus, and popup launch
  integration.
- **CLIamp**: independent floating Kitty window with its own toggle lifecycle.

## Keybindings

| Key | Action |
| --- | --- |
| Tap `SUPER` | Show/hide the normal application launcher |
| `SUPER + SPACE` | Show/hide Pop Launcher |
| `SUPER + E` | Show/hide the file Explorer |
| `SUPER + M` | Show/hide CLIamp |
| `Enter` in Launcher | Launch normally and hide the Kitty window |
| `Enter` in Pop Launcher | Launch the selected GUI app in a centered floating window |

Launcher, Pop Launcher, and Yazi share one managed Kitty OS window and
remote-control socket. CLIamp does not use that session: it has a separate
Kitty window, process, and private remote-control socket.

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
  forward new-window requests to an already-running process.
  Zen uses `--new-window --private-window`; Nautilus uses `--new-window`;
  other apps use `gtk-launch` with their desktop IDs.
- Both launchers remain open and ready for another selection after a popup
  launches. The two interfaces are separate Kitty tabs in the same OS window.
- Press `SUPER + E` to switch to the Explorer tab. If it does not exist yet,
  it is created inside the same OS window.
- Press `SUPER + M` to toggle CLIamp in its own centered floating Kitty
  window. It owns a private Kitty remote-control socket under
  `$XDG_RUNTIME_DIR/launcher/cliamp.sock`. Pressing the shortcut again hides
  that exact Kitty OS window through `kitten @ resize-os-window`; pressing it
  again shows the same window. After showing, the script reapplies the popup
  geometry (**900 × 600**, centered) used by Neovim and Zen. The CLIamp process
  remains alive while hidden, so playback continues without restarting.
- Pressing `q` in Yazi ends that Yazi tab only. The next Explorer toggle
  checks Kitty's live tab list and recreates it if it is missing.
- Closing the managed Kitty window ends the Launcher/Explorer session. The
  next launcher keybinding starts a clean one. Closing CLIamp's Kitty window
  ends CLIamp; the next `SUPER + M` starts a fresh instance.

The launcher controller serializes requests with `flock`. Kitty remote
control is enabled only on the managed launcher instance with
`socket-only`; no global Kitty setting is changed. Kitty's live tab list is
authoritative for tab existence. The launcher state file records the last
requested interface and visibility. Runtime state, private sockets, locks, and
visibility state stay outside the repository. CLIamp visibility is owned by
its private Kitty control socket, not the launcher controller or a Hyprland
special workspace.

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
floating geometry. The helper does not depend on process IDs. CLIamp uses the
same helper and Kitty configuration, but a distinct window class and private
Kitty control socket.

Set `LAUNCHER_BROWSER` to override the Zen executable. The default is
`/opt/zen-browser-bin/zen-bin` when present, otherwise `zen-browser`.

## Dependencies

Core: Bash 5, Kitty/ `kitten`, fzf, Yazi, `flock` (util-linux), `jq`,
and `gtk-launch` (GTK 3).

The optional Hyprland adapter requires Hyprland and the dotfiles' `hl` Lua
API. The shared floating popup helper requires `hyprctl` and `jq`; Zen,
Neovim, image openers, and CLIamp reuse it. Zen Browser is required only for
the private browser opener. Kitty's `kitten icat` provides image viewing.
CLIamp must be installed separately and available on `PATH`.

## Configuration

- Kitty loads `~/.config/kitty/kitty.conf` first, then layers
  `config/launcher/kitty.conf` on top for launcher-only key and tab styling.
  Fonts, palettes, shaders, and other global settings come from the main config
  and are not duplicated. Kitty pane borders are disabled in the color
  palettes.
- The shared launcher Kitty window is centered at **610 × 310** by the
  `launcher-session` window rule in
  `integrations/hyprland/init.lua`. Launcher, Pop Launcher, and Yazi use this
  shared window geometry. CLIamp is a separate floating window using the
  popup helper's **900 × 600** geometry. The terminal font size remains
  controlled by the main Kitty configuration.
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
