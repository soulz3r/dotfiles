# Termux

The repository supports a useful terminal-first subset of the Arch setup on
Android. Run the installer from the cloned repository inside Termux.

## Install

```bash
pkg update
pkg upgrade -y
pkg install -y git bash
git clone https://github.com/soulz3r/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install i
./install l
```

The installer detects Termux through `TERMUX_VERSION`, uses only Termux's `pkg` wrapper, and never invokes pacman, AUR helpers, or sudo. The linking stage configures Zsh through Termux's `chsh -s zsh` command, so new Termux sessions start in Zsh. The package set includes
Fish, Bash, Zsh, Neovim, tmux, fzf, ripgrep, fd, bat, lsd, lazygit, Yazi, Fastfetch,
Chafa, ImageMagick, Clang/LLDB, CMake, Node.js, Python, yt-dlp with its EJS
challenge solver, FFmpeg, and mpv.

Termux packages are installed through `pkg`, not pacman or AUR. The installer
checks package-manager availability and fails the package stage if an update,
upgrade, or package installation fails. It does not attempt to install Arch
desktop components or run the Arch-only application setup.

See [PLATFORMS.md](../../PLATFORMS.md) for the cross-platform feature matrix,
clipboard fallback behavior, and the distinction between automated CI checks
and a real Android device test.

## What works

- Bash, Fish, and Zsh configuration; Zsh is the default login shell.
- Shared Zsh configuration, including history, completion, keybindings, and Termux:API-aware shared tools.
- Neovim configuration and its terminal-based plugin workflow.
- Git, lazygit, tmux, fzf, ripgrep, fd, bat, lsd, and Yazi.
- tmux uses the shared Minmax Phosphor configuration and Termux clipboard when the Termux:API companion app is installed.
- Yazi uses a Termux-specific ANSI theme that follows the palette in
  `soulz3r/minmax.nvim/ports/termux`, plus Android's `termux-open` handler
  and Neovim for text files.
- C development with Clang, Make, CMake, and LLDB where supported by the
  installed Termux repository/device architecture.
- yt-dlp, EJS challenge solving, FFmpeg, and mpv.
- Fastfetch with Chafa-rendered artwork.
- Termux colors and optional display settings.

## What is intentionally not installed

These parts of the Arch desktop environment do not map directly to the
Termux terminal session:

- Hyprland, Hyprlock, Wayland portals, Kitty, and the floating launcher.
- Arch/AUR-only CLIamp and the BoxTube Kitty popup integration.
- Docker Desktop-style workflows and desktop-only applications such as
  Dolphin, Spotify, Zen, and KDE Connect.

Yazi is configured as a normal Termux application, not through the Arch
Super+E popup. Launch it with `yazi`. Text files open in Neovim; images,
PDFs, audio, and video are handed to Android through `termux-open`.

Termux's standard terminal does not provide Kitty's graphics protocol, so
Yazi's inline image preview is not assumed to work. Open image files with
Android's associated viewer instead.

mpv is available for terminal/audio playback on Android. Its Termux build
disables desktop video output backends, so do not expect the Arch desktop
mpv experience.

## Termux:API

The `termux-api` package only installs the command-line clients. Install the
separate **Termux:API Android app** from the same distribution source as the
Termux app, then grant its requested Android permissions. The Fish helpers
are defined only when their corresponding commands are available.

Useful commands include:

- `tclip` / `tpaste`: Android clipboard.
- `topen` / `turl` / `tshare`: Android app intents and sharing.
- `tnotify` / `ttoast`: notifications and toast messages.
- `tbattery` / `twifi`: device status.
- `tawake` / `tasleep`: wake-lock control.
- `tstorage`: grant shared-storage access.

For shared storage, run `termux-setup-storage` once and approve Android's
permission prompt. Work inside Termux's private home for executable files,
Git repositories, and build output. Android shared storage does not support
normal Unix permissions or executable files reliably.

## Colors

The Termux ANSI palette lives only in
[`soulz3r/minmax.nvim/ports/termux`](https://github.com/soulz3r/minmax.nvim/tree/main/ports/termux).
The installer reuses the Neovim plugin checkout when available, or clones MinMax
outside the dotfiles repository, then links the Phosphor palette to
`~/.termux/colors.properties`. It reloads settings when
`termux-reload-settings` is available. Termux Neovim also uses MinMax Phosphor
as its fixed default colorscheme.

### Termux Launcher (PickleHik3 fork)

The launcher has a separate surface renderer. Its palette file controls semantic
colors, but wallpaper-derived colors and the glass Look can still make the
interface appear different from the terminal. For a stable MinMax appearance:

1. Open the launcher's Theme & fonts settings and turn **Wallpaper colors** off.
2. Set **App theme** to **Dark**.
3. Open Appearance → Look and choose **Solid** as the starting point.
4. In Theme & fonts, turn off **Wallpaper** if you do not want the system
   wallpaper showing through launcher surfaces.
5. Reload Termux settings after palette changes with
   `termux-reload-settings`.

The canonical launcher palette uses the same `#151822` base for
`surface`, `surface_dim`, and `surface_container_lowest`, avoiding the
near-black pockets that made the previous launcher appearance uneven. The
other container levels remain progressively lighter, with the MinMax spectral
accents preserved. Wallpaper access is only needed for wallpaper-blurred glass;
it is not required for the Solid look.

Yazi's Termux theme uses named ANSI colors rather than fixed RGB values. This
lets the file manager follow the same palette instead of fighting the
terminal's configured colors.

## Display settings

`termux.properties.example` is an optional example, not an automatically
linked file. Merge its settings into `~/.termux/termux.properties` rather
than replacing the file, because users often keep custom extra-key layouts
and keyboard settings there. Run `termux-reload-settings` after editing.

## Fastfetch

The Termux Fastfetch profile uses Chafa for a text-rendered logo instead of
the Kitty graphics protocol. The image is rendered as a static first frame.
Chafa and ImageMagick are installed by the Termux package list.
