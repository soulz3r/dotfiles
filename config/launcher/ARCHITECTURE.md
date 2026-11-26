# Launcher Architecture

The implementation lives at `config/launcher/` in `soulz3r/dotfiles`.

## Product definition

A terminal-first application launcher and file Explorer assembled from fzf,
Kitty, Yazi, and optional desktop integrations.

## Architectural decisions

### Shared launcher session

The normal Launcher, Pop Launcher, and Explorer share one managed Kitty OS
window and one private remote-control Unix socket. Each interface lives in its
own persistent Kitty tab.

- Tap Super toggles the normal Launcher.
- Super + Space toggles Pop Launcher.
- Super + E toggles the Explorer.
- The normal Launcher lists visible desktop applications. Enter launches the
  selected desktop ID asynchronously through `gtk-launch` and hides the Kitty
  window.
- Pop Launcher uses the same fzf layout and theme, but its tab title is
  `Pop Launcher`. It excludes desktop entries marked `Terminal=true`.
- Enter in Pop Launcher routes every selected desktop ID through
  `integrations/hyprland/open-app-popup.sh`.
- The popup adapter launches through Hyprland's Lua `hl.dsp.exec_cmd`
  dispatcher. It snapshots existing client addresses, waits for the new
  client, then focuses it by address. This handles apps such as Zen that
  forward new-window requests to an already-running process. Zen uses
  `--new-window --private-window`; Nautilus uses `--new-window`; other
  desktop entries use `gtk-launch`.
- The Explorer is created as a separate Kitty tab. Pressing `q` in Yazi ends
  only that tab; the next Explorer toggle recreates it if missing.
- Toggling the currently visible launcher interface hides the shared OS
  window. Toggling another interface focuses its tab and shows the window.

The managed Kitty window is centered at 610 × 310 by the
`launcher-session` rule in `integrations/hyprland/init.lua`. All tabs share
this geometry; Kitty does not create a separate OS window for each interface.

The controller serializes requests with `flock`. Kitty remote control is
enabled only on the managed instance with `allow_remote_control=socket-only`.
The state file under `$XDG_RUNTIME_DIR/launcher/session.state` records the
last requested interface and visibility. Kitty's live tab list remains
authoritative for tab existence.

### Independent CLIamp window

CLIamp is deliberately outside the shared launcher Kitty session.

- Super + M runs `bin/toggle-cliamp`.
- On first use, it launches CLIamp in a separate Kitty OS window using the
  same user Kitty configuration and the shared `open-popup.sh` floating
  geometry helper.
- Its dedicated Kitty class is `launcher-cliamp`.
- It has a private Kitty remote-control socket at
  `$XDG_RUNTIME_DIR/launcher/cliamp.sock`, separate from the shared launcher
  socket.
- Repeating Super + M uses `kitten @ resize-os-window` to hide or show that
  exact Kitty OS window. The Kitty process remains alive while hidden, so
  playback continues without restarting.
- Closing the CLIamp window ends the process. The next shortcut creates a
  fresh instance.
- Launcher visibility, tabs, sockets, and controller state do not control
  CLIamp.

This uses the same Kitty configuration and floating-window behavior without
sharing the same Kitty process or lifecycle.

### Responsibility ownership

| Responsibility | Owner |
| --- | --- |
| Desktop-entry discovery and GUI filtering | `lib/applications.sh`, `lib/desktop-entry.sh` |
| Fuzzy selection and persistent loops | `bin/launcher`, fzf |
| Normal application launch | `gtk-launch` |
| Popup application launch and geometry | `integrations/hyprland/open-app-popup.sh`, `open-popup.sh` |
| Keybindings and launcher window rule | `integrations/hyprland/init.lua` |
| Shared launcher session lifecycle | `bin/launcherctl` |
| Independent CLIamp lifecycle | `bin/toggle-cliamp` |
| File navigation and file opener policy | Yazi, `yazi/` |
| Runtime sockets, locks, and state | `$XDG_RUNTIME_DIR/launcher` |

## File-opening contract

Yazi owns navigation and uses this project's private configuration:

- Directories: Yazi navigation.
- Text and source: Neovim in a dedicated floating Kitty window.
- PDF: Zen in a floating private window.
- Images: Kitty `icat` in a dedicated floating Kitty window.
- Other files: Yazi defaults.

The Neovim and image openers, Zen file opener, and CLIamp share
`integrations/hyprland/open-popup.sh` for floating geometry. The helper uses
Hyprland's Lua dispatcher to launch the command, snapshots existing client
addresses, waits for the newly created client, and focuses it by address. It
does not rely on the launch process PID, which may belong to an already-running
app. The image viewer runs `kitten icat` inside its own Kitty window and exits
when a key is pressed.

## Reliability and security

- Never evaluate desktop-entry `Exec` values as shell source.
- Respect XDG application directory precedence. A user Hidden entry masks
  the same system desktop ID.
- Filter `Type`, `Hidden`, `NoDisplay`, `TryExec`, `OnlyShowIn`, and
  `NotShowIn`; Pop Launcher additionally filters `Terminal=true`.
- Quote paths and arguments.
- Keep sockets, locks, state, and logs outside the repo.
- Use a private runtime directory and socket-only Kitty remote control.
- Serialize shared launcher interface toggles through one controller and one
  lock. CLIamp visibility is independently owned by Hyprland's special
  workspace.
- Never kill processes by broad name or match unrelated Kitty windows.

## Tests and manual validation

Automated tests cover shell syntax, desktop-entry discovery and locale
fallback, GUI-only filtering, fzf cancellation, popup command construction,
mocked new-client detection and geometry dispatch, and session-controller tab
recovery. They do not require a running compositor. Manual validation should
verify the actual Kitty tabs, focus, hide/show behavior, popup geometry,
CLIamp playback persistence, and Yazi recreation.

## Non-goals

Replacing fzf, Kitty, or Yazi; building a custom GUI/file manager; a plugin
marketplace; supporting every compositor immediately; managing unrelated
applications or processes.
