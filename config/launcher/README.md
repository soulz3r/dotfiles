# Launcher

A terminal-first application launcher with independent configurable floating utilities,
integrated into this dotfiles repository. The implementation lives in
`config/launcher/`.

It composes existing tools:

- **Kitty**: one persistent managed OS window and private remote-control socket
  for Launcher, Pop Launcher, and Sessions; separate managed Kitty windows for Herdr, BoxTube, Yazi, CLIamp, Neovim, and btop.
- **fzf**: persistent application selection interface.
- **Yazi**: independent floating file manager with its own toggle lifecycle.
- **Neovim**: independent floating editor with its own toggle lifecycle.
- **btop**: independent floating system monitor with its own toggle lifecycle.
- **Hyprland**: keybindings, the shared launcher window rule, focus, and popup launch integration.
- **CLIamp**: independent floating Kitty window with its own toggle lifecycle.

## Keybindings

| Key | Action |
| --- | --- |
| Tap `SUPER` | Show/hide the normal application launcher |
| `SUPER + SPACE` | Show/hide Pop Launcher |
| `SUPER + A` | Show/hide Herdr |
| `SUPER + Y` | Show/hide BoxTube |
| `SUPER + E` | Show/hide independent Yazi |
| `SUPER + M` | Show/hide CLIamp |
| `SUPER + N` | Show/hide Neovim |
| `SUPER + ESC` | Show/hide btop system monitor |
| `SUPER + SHIFT + Q` | Show/hide Sessions menu |
| `Enter` in Launcher | Launch normally and hide the Kitty window |
| `Enter` in Pop Launcher | Launch the selected GUI app in a centered floating window |

Launcher, Pop Launcher, and Sessions share one managed Kitty OS window and
remote-control socket, each in its own persistent tab. Sessions provides Suspend, Exit Hyprland, Reboot, and Shutdown; Reboot and
Shutdown require a second confirmation. Herdr, BoxTube, Yazi, CLIamp, Neovim, and btop each have their own
Kitty window, process, private socket, lock, and visibility state, managed by `bin/popupctl`.

## Lifecycle

The first invocation starts the requested interface and keeps it alive.

- Tap `SUPER` to toggle the normal Launcher. It lists visible desktop
  applications; Neovim is excluded from both launcher modes because it has its own `SUPER + N` toggle.
- Press `SUPER + SPACE` to toggle Pop Launcher. It uses the same fzf theme
  and layout, but its Kitty tab is titled `Pop Launcher` and it filters out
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
- Press `SUPER + A` to toggle Herdr in its own monitor-filling floating Kitty window. Hiding it keeps the same Herdr process alive.
- Press `SUPER + Y` to toggle BoxTube in its own monitor-filling floating Kitty window. Hiding it keeps the same BoxTube process alive.
- Press `SUPER + E` to toggle Yazi in its own centered **900 × 600** Kitty
  floating window. It uses the launcher's Kitty configuration and private
  Hackerman Yazi configuration. Hiding it preserves the running Yazi process,
  current directory, tabs, and navigation state. Pressing `q` exits Yazi and
  closes its Kitty window; the next toggle starts a fresh instance.
- Press `SUPER + SHIFT + Q` to toggle the **Sessions** tab in the shared
  launcher window. Suspend starts Hyprlock, waits until its lock layer is mapped, then suspends.
  Exit Hyprland runs Hyprlock and waits for it to be dismissed before using
  Hyprland's native `hyprctl dispatch exit` command. Reboot and Shutdown require explicit confirmation.
- Press `SUPER + N` to toggle Neovim in its own centered **900 × 600**
  floating Kitty window. Its private socket is
  `$XDG_RUNTIME_DIR/launcher/neovim.sock`. Hiding it preserves the running
  Neovim session; closing Neovim closes the window and the next toggle starts
  a fresh instance.
- Press `SUPER + ESC` to toggle btop in its own centered **900 × 600**
  floating Kitty window. Its private socket is
  `$XDG_RUNTIME_DIR/launcher/btop.sock`. Hiding it preserves the running
  monitor; closing btop closes the window and the next toggle starts a fresh
  instance.
- Press `SUPER + M` to toggle CLIamp in its own centered **900 × 600**
  floating Kitty window. Its private socket is
  `$XDG_RUNTIME_DIR/launcher/cliamp.sock`. Hiding the window leaves CLIamp
  and playback running; showing it restores the same window.
- Closing any independent popup's Kitty window ends that application's process.
  The next corresponding keybinding starts a fresh instance.

The shared launcher controller serializes Launcher/Pop Launcher requests
with `flock`. All six independent utilities use one popup controller with
per-app locks and private Kitty sockets. Kitty remote control is enabled only on each managed
instance with `socket-only`; no global Kitty setting is changed. Runtime
state, private sockets, locks, and visibility state stay outside the repo.

## File opening

- Directories: Yazi navigation.
- Text and source: Neovim in its own centered floating Kitty window. Yazi
  remains available in its independent window.
- PDF: Zen in a centered floating private window.
- Images: Kitty `icat` in its own centered floating Kitty window. Press any
  key in the viewer to close it.
- Other files: Yazi's normal opener behavior.

Herdr, BoxTube, Yazi, CLIamp, Neovim, and btop use the shared popup manager
and Hyprland popup helper. The manager owns their Kitty sockets, toggle state,
geometry restoration, and per-app configuration. It snapshots existing clients,
launches the requested command through Hyprland's Lua dispatcher, then
focuses the newly created client by address. The helper does not depend on
process IDs.

Set `LAUNCHER_BROWSER` to override the Zen executable. The default is
`/opt/zen-browser-bin/zen-bin` when present, otherwise `zen-browser`.

## Dependencies

Core: Bash 5, Kitty/`kitten`, fzf, Yazi, `flock` (util-linux), `jq`,
and `gtk-launch` (GTK 3). Sessions actions additionally use Hyprlock, `systemctl`, and `hyprctl`.

The Hyprland adapter requires Hyprland and the dotfiles' `hl` Lua API. The
popup manager requires Kitty/`kitten`, `hyprctl`, `jq`, and `flock`; Herdr,
BoxTube, Yazi, CLIamp, Neovim, and btop must be installed for their profiles. Zen,
Neovim, image openers, Yazi, and CLIamp reuse the shared floating helper. Zen Browser is required
only for the private browser opener. Kitty's `kitten icat` provides image
viewing. CLIamp and btop must be installed separately and available on `PATH`.

## Configuration

- Kitty loads `~/.config/kitty/kitty.conf` first, then layers
  `config/launcher/kitty.conf` on top for launcher-only key and tab styling.
  Fonts, palettes, shaders, and other global settings come from the main
  config and are not duplicated.
- The shared launcher Kitty window is centered at **610 × 310** by the
  `launcher-session` rule in `integrations/hyprland/init.lua`. Launcher,
  Pop Launcher, and Sessions use this shared window. Yazi, CLIamp, Neovim, and btop each have their
  own **900 × 600** centered rules in the same integration.
- fzf options and the Hackerman palette:
  `config/fzf/theme.sh`, loaded only by this launcher.
- Yazi's private configuration, including its Hackerman theme:
  `config/launcher/yazi/`, selected through `YAZI_CONFIG_HOME`.
- Runtime state: `$XDG_RUNTIME_DIR/launcher`.
- Independent popup profiles: `config/popups.json`, loaded by `bin/popupctl`.
- Logs: `$XDG_STATE_HOME/launcher` (or `~/.local/state`).

No global fzf or Yazi configuration is modified.

## Popup configuration

Edit `config/popups.json` to customize each independent popup without editing its toggle script:

- **Geometry:** `monitor` fills a monitor, `percent` uses independent width/height percentages, and `fixed` uses logical pixel dimensions.
- **Position:** `center`, `top-left`, or `custom` with monitor-relative `x`/`y` offsets.
- **Appearance:** Kitty opacity, padding, decorations, border width, floating behavior, dimming, and focus behavior.
- **Restore behavior:** bounded retry count and interval. On every show, the manager reapplies Kitty's OS-window pixel size and Hyprland's logical size/position, preventing Kitty's remembered smaller dimensions from winning a race after the window is mapped.

The six app profiles inherit shared defaults and can override geometry, appearance, and restore behavior. Herdr and BoxTube default to monitor-filling profiles; the other four default to centered 900 × 600 profiles. The monitor's active geometry, scale, and transform are read at runtime, so no display resolution is hardcoded.

All six `toggle-*` scripts are intentionally thin wrappers around `bin/popupctl`. Hiding a popup keeps its Kitty process and application state alive; showing it restores the same window instead of launching a replacement.

## Development

Run checks with:

```bash
bash config/launcher/tests/run.sh
```
