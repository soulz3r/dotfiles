# FreeBSD setup

The installer supports FreeBSD 15.x amd64 with the native `pkg` package manager.

## Requirements

- FreeBSD 15.x amd64
- Network access to the configured FreeBSD package repository
- Bash and Git for the initial clone
- `doas` or `sudo` for package installation and system Zsh startup setup, or run as root

## Install

```sh
doas pkg install -y git bash
mkdir -p ~/Projects
git clone --branch beta https://github.com/soulz3r/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install
```

The default desktop run installs the selected FreeBSD package manifest
(including Kitty), links supported configurations, and synchronizes Neovim.
Deja, CLIAMP, Maple Mono NF CN, and the managed yt-dlp virtual environment are
optional stages and are not part of the base package setup.

Run `./install --deja`, `./install --cliamp`, `./install --fonts`, or
`./install --yt-dlp` to install those extras independently. Use
`./install full --profile terminal --yes` for a terminal-only profile or
`./install full --profile minimal --yes` for the minimal profile.

Use `./install -i` for packages only, `./install -l` to link configs, or
`./install --repair` to repair links and synchronize Neovim plugins. Use
`./install --check` for read-only diagnostics and `./install --dry-run` to
preview the default installation plan. See [PLATFORMS.md](PLATFORMS.md) for
the support matrix, clipboard behavior, and validation details.

## Configuration layout

Shared CLI tools live under `config/tools/<tool>`. Each tool owns its native
configuration and shell adapters. The installer links the tool tree to
`~/.config/dotfiles/tools`; Bash, Zsh, and Fish load only the adapter written
for that shell. Native configs such as Git, bat, Fastfetch, lsd, and Oh My Posh
are linked to their normal XDG locations.

The FreeBSD profile also links Bash, Zsh, Fish, Neovim, Kitty, i3, tmux, standalone
Vim, Fontconfig, and Codex configuration. The package manifest includes the Xorg server,
`startx` from `xinit`, and `xset`; the installer links a managed `~/.xinitrc` that starts i3. Run `startx` from a local console, or choose i3 from an installed display manager.
On systems with an AMD display controller, the installer also detects the PCI device and installs `xf86-video-amdgpu` plus `gpu-firmware-kmod`. Loading or enabling kernel modules remains an explicit system-administration step.

The i3 profile includes native FreeBSD volume controls through mixer(8), an X11 display helper, session startup, and optional compositor, notification, screenshot, and clipboard integrations.
Zsh's system startup file is configured at `/usr/local/etc/zshenv` so its user
configuration lives under `~/.config/zsh`.

LLVM 19 is installed under `/usr/local/llvm19/bin`; the shared environment
adapter adds it to PATH for Bash, Zsh, and Fish.

Git's syntax-highlighting pager is the `git-delta` package (executable `delta`). Do not install FreeBSD's unrelated `delta` package; it conflicts with `git-delta`. If that package is already installed, remove it with `doas pkg delete delta` before installing the dotfiles packages. The linker only enables the pager after validating the executable.

CLIAMP can be built from its upstream Go module with `./install --cliamp` and
is installed under `~/.local/bin`. The installer includes FreeBSD's native
`alsa-lib` compatibility package and the codec development libraries required
by the build.

YouTube playback uses an isolated, dotfiles-managed upstream yt-dlp installation
at `~/.local/share/dotfiles/yt-dlp/venv`. The installer creates or repairs this
Python virtual environment and upgrades `yt-dlp[default]`. Deno is installed
through `pkg` as the JavaScript runtime. A small launcher at
`~/.local/bin/yt-dlp` selects this environment without overwriting FreeBSD's
package-managed `/usr/local/bin/yt-dlp`.

CLIAMP's `ytdlp_path` points directly to that managed launcher. The installer
rebuilds CLIAMP from upstream so the binary understands the configured path,
then links the Minmax Phosphor theme and `config.toml` into
`~/.config/cliamp`. YouTube and YouTube Music use Firefox cookies
(`cookies_from = "firefox"`); sign in to YouTube in Firefox before launching
CLIAMP. No Google OAuth client is needed 
for this cookie-based setup. Other account-backed providers remain user-configured
through `cliamp setup`.

The installer preserves unmanaged destinations by default. Use `--force` to
replace them after making a backup, or `--ask` for one interactive confirmation covering all unmanaged destinations encountered during linking. Privileged steps use normal `sudo` or `doas` prompts. Logs are
stored under `~/.local/state/dotfiles/logs/` (or `$XDG_STATE_HOME`).

## Deliberately left to the user

The installer does not change the login shell, enable system services, configure
audio, install or configure XFCE, load kernel modules, or change unrelated
system startup settings.
