# Launcher Architecture

The implementation lives at `config/launcher/` in `soulz3r/dotfiles`.

## Product definition

A terminal-first application launcher with independent floating utilities,
assembled from fzf, Kitty, Yazi, btop, and optional desktop integrations.

## Architectural decisions

### Shared launcher session

The normal Launcher, Pop Launcher, and Sessions share one managed Kitty OS
window and one private remote-control Unix socket. Each interface lives in
its own persistent Kitty tab.

- Tap Super toggles the normal Launcher.
- Super + Space toggles Pop Launcher.
- The normal Launcher lists visible desktop applications, excluding Neovim.
  Neovim has its own independent Kitty window controlled by Super + N.
- Pop Launcher uses the same fzf layout and theme, but its tab title is
  `Pop Launcher`. It excludes Neovim and desktop entries marked `Terminal=true`.
- Sessions uses the same fzf layout and theme in a `Sessions` tab. It offers Suspend, Exit Hyprland, Reboot, and Shutdown. Exit Hyprland runs Hyprlock and waits for it to be dismissed before calling
  the native `hyprctl dispatch exit` dispatcher. Suspend waits for Hyprlock's
  mapped layer before asking systemd to suspend.
  Reboot and Shutdown require a separate confirmation selection.
- Enter in Pop Launcher routes every selected desktop ID through
  `integrations/hyprland/open-app-popup.sh`.
- The popup adapter launches through Hyprland's Lua `hl.dsp.exec_cmd`
  dispatcher. It snapshots existing client addresses, waits for the new
  client, then focuses it by address. This handles apps such as Zen that
  forward new-window requests to an already-running process.
- Toggling the currently visible launcher interface hides the shared OS
  window. Toggling another interface focuses its tab and shows the window.

The managed Kitty window is centered at 610 × 310 by the
`launcher-session` rule in `integrations/hyprland/init.lua`. Launcher, Pop Launcher, and Sessions use this shared geometry.

The controller serializes requests with `flock`. Kitty remote control is
enabled only on the managed instance with `allow_remote_control=socket-only`.
The state file under `$XDG_RUNTIME_DIR/launcher/session.state` records the
last requested interface and visibility. Kitty's live tab list remains
authoritative for tab existence.

### Independent Yazi window

Yazi is deliberately outside the shared launcher Kitty session, just like
CLIamp.

- Super + E runs `bin/toggle-yazi`.
- On first use, it launches the existing `bin/explorer` entry point in a
  separate Kitty OS window using the same user Kitty configuration and the
  shared `integrations/hyprland/open-popup.sh` floating geometry helper.
- Its dedicated Kitty class is `launcher-yazi`, with a centered 900 × 600
  Hyprland window rule.
- It has a private Kitty remote-control socket at
  `$XDG_RUNTIME_DIR/launcher/yazi.sock`, independent of the launcher and
  CLIamp sockets.
- Repeating Super + E hides or shows that exact Kitty OS window through
  `kitten @ resize-os-window`. Yazi remains alive while hidden, preserving
  its current directory, tabs, and navigation state.
- Pressing `q` exits Yazi. Kitty's `close_on_child_death=yes` closes the
  dedicated window; the next shortcut starts a fresh instance.
- The compatibility command `bin/toggle-explorer` forwards to
  `bin/toggle-yazi`; no Explorer tab is created in the shared session.

Yazi uses the private configuration in `config/launcher/yazi/`, selected by
`YAZI_CONFIG_HOME` in `bin/explorer`. Its Neovim, Zen, and image openers
remain unchanged.

### Independent CLIamp window

CLIamp is deliberately outside the shared launcher Kitty session.

- Super + M runs `bin/toggle-cliamp`.
- On first use, it launches CLIamp in a separate Kitty OS window using the
  same user Kitty configuration and the shared `open-popup.sh` geometry helper.
- Its dedicated Kitty class is `launcher-cliamp`, with a centered 900 × 600
  Hyprland window rule.
- It has a private Kitty remote-control socket at
  `$XDG_RUNTIME_DIR/launcher/cliamp.sock`, separate from the launcher and
  Yazi sockets.
- Repeating Super + M hides or shows that exact Kitty OS window. The Kitty
  process remains alive while hidden, so playback continues without restarting.
- Closing the CLIamp window ends the process. The next shortcut creates a
  fresh instance.

Yazi, CLIamp, Neovim, and btop use the same window dimensions and popup helper, but each
owns its own Kitty process, socket, lock, and visibility state. None is
controlled by the shared launcher controller.

### Independent Neovim window

Neovim is deliberately outside the shared Launcher Kitty session, just like
Yazi and CLIamp.

- Super + N runs `bin/toggle-neovim`.
- On first use, it launches `nvim` in a separate Kitty OS window through the
  shared `integrations/hyprland/open-popup.sh` helper.
- Its dedicated Kitty class is `launcher-neovim`, with a centered 900 × 600
  Hyprland window rule.
- It has a private Kitty remote-control socket at
  `$XDG_RUNTIME_DIR/launcher/neovim.sock`, separate from Launcher, Yazi, and
  CLIamp sockets.
- Repeating Super + N hides or shows that exact Kitty OS window. Neovim stays
  alive while hidden, preserving the current editing session.
- Closing Neovim closes its Kitty window; the next shortcut starts a fresh
  instance.

### Independent btop window

btop is deliberately outside the shared launcher Kitty session, like Yazi,
CLIamp, and Neovim.

- Super + Escape runs `bin/toggle-btop`.
- On first use, it launches btop in a separate Kitty OS window through the
  shared `integrations/hyprland/open-popup.sh` helper.
- Its dedicated Kitty class is `launcher-btop`, with a centered 900 × 600
  Hyprland window rule.
- It has a private Kitty remote-control socket at
  `$XDG_RUNTIME_DIR/launcher/btop.sock`, separate from every other managed
  window.
- Repeating Super + Escape hides or shows that exact Kitty OS window.
  btop remains running while hidden.
- Closing btop closes its Kitty window; the next shortcut starts a fresh
  instance.

### Responsibility ownership

| Responsibility | Owner |
| --- | --- |
| Desktop-entry discovery and GUI filtering | `lib/applications.sh`, `lib/desktop-entry.sh` |
| Fuzzy selection and persistent loops | `bin/launcher`, fzf |
| Normal application launch | `gtk-launch` |
| Popup application launch and geometry | `integrations/hyprland/open-app-popup.sh`, `open-popup.sh` |
| Keybindings and window rules | `integrations/hyprland/init.lua` |
| Shared launcher session lifecycle | `bin/launcherctl` |
| Session actions and confirmation | `bin/sessions` |
| Independent Yazi lifecycle | `bin/toggle-yazi`, `bin/explorer` |
| Independent CLIamp lifecycle | `bin/toggle-cliamp` |
| Independent Neovim lifecycle | `bin/toggle-neovim` |
| Independent btop lifecycle | `bin/toggle-btop` |
| File navigation and file opener policy | Yazi, `yazi/` |
| Runtime sockets, locks, and state | `$XDG_RUNTIME_DIR/launcher` |

## File-opening contract

Yazi owns navigation and uses this project's private configuration:

- Directories: Yazi navigation.
- Text and source: Neovim in a dedicated floating Kitty window.
- PDF: Zen in a floating private window.
- Images: Kitty `icat` in a dedicated floating Kitty window.
- Other files: Yazi defaults.

The Neovim and image openers, Zen file opener, and independent Yazi window
share `integrations/hyprland/open-popup.sh` for floating geometry. The helper
uses Hyprland's Lua dispatcher to launch the command, snapshots existing
client addresses, waits for the newly created client, and focuses it by
address. It does not rely on the launch process PID, which may belong to an
already-running app. The image viewer runs `kitten icat` inside its own Kitty
window and exits when a key is pressed.

## Reliability and security

- Never evaluate desktop-entry `Exec` values as shell source.
- Respect XDG application directory precedence. A user Hidden entry masks
  the same system desktop ID.
- Filter `Type`, `Hidden`, `NoDisplay`, `TryExec`, `OnlyShowIn`, and
  `NotShowIn`; Pop Launcher additionally filters `Terminal=true`.
- Quote paths and arguments.
- Keep sockets, locks, state, and logs outside the repo.
- Use private runtime directories and socket-only Kitty remote control.
- Serialize shared launcher interface toggles through one controller and one
  lock. Yazi, CLIamp, and Neovim each have separate locks and private sockets.
- Never kill processes by broad name or match unrelated Kitty windows.

## Tests and manual validation

Automated tests cover shell syntax, desktop-entry discovery and locale
fallback, GUI-only filtering, fzf cancellation, popup command construction,
mocked new-client detection and geometry dispatch, shared-session tab
recovery, Sessions actions and destructive-action confirmation, and
independent Yazi/CLIamp/Neovim/btop hide-show lifecycles. They do not
require a running compositor. Manual validation should verify actual Kitty
windows, focus, hide/show behavior, popup geometry, CLIamp playback
persistence, Yazi navigation persistence, and Yazi recreation after `q`.

## Non-goals

Replacing fzf, Kitty, or Yazi; building a custom GUI/file manager; a plugin
marketplace; supporting every compositor immediately.
