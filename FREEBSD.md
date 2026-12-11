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

The default run installs the FreeBSD package manifest, downloads the official
FreeBSD amd64 Oh My Posh binary when missing, installs the checksum-verified
Maple Mono NF CN v7.9 hinted font, and links supported dotfiles.

Use `./install i` for packages only or `./install l` to link configs. See [PLATFORMS.md](PLATFORMS.md) for the support matrix, clipboard behavior, and validation details.

## Configuration layout

Shared CLI tools live under `config/tools/<tool>`. Each tool owns its native
configuration and shell adapters. The installer links the tool tree to
`~/.config/dotfiles/tools`; Bash, Zsh, and Fish load only the adapter written
for that shell. Native configs such as Git, bat, Fastfetch, lsd, and Oh My Posh
are linked to their normal XDG locations.

The FreeBSD profile also links Bash, Zsh, Fish, Neovim, Kitty, tmux, standalone
Vim, Fontconfig, and Codex configuration. Zsh's system startup file is configured
at `/usr/local/etc/zshenv` so its user configuration lives under
`~/.config/zsh`.

LLVM 19 is installed under `/usr/local/llvm19/bin`; the shared environment
adapter adds it to PATH for Bash, Zsh, and Fish.

Git's syntax-highlighting pager is the `git-delta` package (executable `delta`). Do not install FreeBSD's unrelated `delta` package; it conflicts with `git-delta`. If that package is already installed, remove it with `doas pkg delete delta` before installing the dotfiles packages. The linker only enables the pager after validating the executable.

<<<<<<< HEAD
CLIAMP is built from its upstream Go module during the package stage and installed
under `~/.local/bin`. The installer includes FreeBSD's native `alsa-lib` compatibility
package and the codec development libraries required by the build, then links the
Minmax Phosphor theme and `config.toml` into `~/.config/cliamp`. YouTube and YouTube
Music are enabled with Firefox cookie access (`cookies_from = "firefox"`); sign in
to YouTube in Firefox before launching CLIAMP. No Google OAuth client is needed
||||||| 7c93555
=======
CLIAMP is built from its upstream Go module during each package-install
stage and installed under `~/.local/bin`. The installer includes FreeBSD's native
`alsa-lib` compatibility package and the codec development libraries required by
the build.

YouTube playback uses an isolated, dotfiles-managed upstream yt-dlp installation at
`~/.local/share/dotfiles/yt-dlp/venv`. The installer creates or repairs this Python
virtual environment and upgrades `yt-dlp[default]` on every full install or
`./install i` run. The `default` extra keeps yt-dlp's `yt-dlp-ejs` challenge
solver in sync with yt-dlp. Deno is installed and upgraded through `pkg` as the
JavaScript runtime. A small launcher at `~/.local/bin/yt-dlp` selects this environment without
overwriting FreeBSD's package-managed `/usr/local/bin/yt-dlp`.

CLIAMP's `ytdlp_path` points directly to that managed launcher, so it does not
depend on shell PATH ordering. The installer rebuilds CLIAMP from its current
upstream Go module so the binary understands the configured yt-dlp path. It then
links the Minmax Phosphor theme and `config.toml` into `~/.config/cliamp`.
YouTube and YouTube Music use Firefox cookies (`cookies_from = "firefox"`); sign
in to YouTube in Firefox before launching CLIAMP. No Google OAuth client is needed
>>>>>>> cd780a80a1f13914236a053b9ba58d733880935b
for this cookie-based setup. Other account-backed providers remain user-configured
through `cliamp setup`.

The installer checks existing destinations and asks before replacing unmanaged
files or directories. It preserves existing Zsh history and completion cache
when migrating them to XDG state/cache locations.

## Deliberately left to the user

The installer does not change the login shell, enable system services, configure
audio, install or configure XFCE, load kernel modules, or change unrelated
system startup settings.
