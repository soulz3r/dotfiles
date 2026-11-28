# BoxTube setup and troubleshooting

This directory contains the dotfiles defaults and operational notes for the
BoxTube installation managed by `utils/installs`.

## Install and update

Run from the dotfiles repository:

```bash
./install i
```

The installer keeps BoxTube in
`${XDG_DATA_HOME:-~/.local/share}/boxtube`, updates the venv's yt-dlp
installation with the `default` extra, and applies the dotfiles-managed Vim
keybinding patch to the editable upstream checkout. The patch is idempotent and
fails clearly if upstream changes the expected source structure. The manual
equivalent for yt-dlp is:

```bash
BOXTUBE_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/boxtube"
"$BOXTUBE_HOME/.venv/bin/python" -m pip install --upgrade 'yt-dlp[default]'
```

That extra includes the matching `yt-dlp-ejs` package. YouTube playback needs
both a supported JavaScript runtime and the EJS challenge solver scripts. The
runtime is detected by BoxTube; Deno is preferred, with Node.js as a fallback.
The installer checks that the EJS package is present and runs `pip check`.

## Browser cookies and sign-in

During `./install i`, the installer asks which browser contains your YouTube
login. It supports Zen, Firefox, Chrome, Chromium, Brave, Edge, Vivaldi, and
Opera. Press Enter to skip sign-in setup; public search and ordinary playback
still work without cookies.

The installer exports the browser cookies with the BoxTube virtualenv's
`yt-dlp` and stores them at
`$XDG_CONFIG_HOME/boxtube/cookies.txt` (default:
`~/.config/boxtube/cookies.txt`). It also stores the selected browser spec in
`~/.config/boxtube/env` as the exported `BOXTUBE_BROWSER` variable. Interactive
Bash loads that file automatically.

Zen and Firefox use Firefox-compatible cookie extraction. The installer
searches the usual profile locations and asks you to choose if multiple
profiles exist. If Firefox is installed with a custom profile location, it
asks for the full profile directory containing `cookies.sqlite`. For Chromium
browsers, yt-dlp detects the default profile.

**Close the browser completely before exporting.** The cookie file contains
active login credentials. It is created with mode `600`; never commit it,
upload it, or share its contents. If you change browsers or profiles, remove
the existing `cookies.txt` and `env` files, then rerun `./install i`.

## Playback cookies are not feed cookies

Keep this setting in `${XDG_CONFIG_HOME:-$HOME/.config}/boxtube/config.toml`:

```toml
playback_cookies = false
```

BoxTube reads `cookies.txt` for personalized feeds automatically. Playback
cookies are a separate opt-in used for private or members-only videos and can
break ordinary playback by forcing authenticated web extraction.

## Diagnose playback

Check the exact yt-dlp used by BoxTube and verify the EJS package:

```bash
BOXTUBE_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/boxtube"
"$BOXTUBE_HOME/.venv/bin/yt-dlp" --version
"$BOXTUBE_HOME/.venv/bin/python" -m pip show yt-dlp-ejs
deno --version
```

Then test a single public video without downloading it:

```bash
BOXTUBE_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/boxtube"
"$BOXTUBE_HOME/.venv/bin/yt-dlp" \
  --simulate --list-formats \
  "https://www.youtube.com/watch?v=VIDEO_ID"
```

If the EJS package is missing or yt-dlp is stale, rerun `./install i` or run
the update command above. Do not enable playback cookies as a workaround for
JavaScript challenge failures.


## Vim-style navigation

The installer applies a small, idempotent patch to the editable BoxTube source:

| Key | Main grid | Video player |
|---|---|---|
| `h` / `j` / `k` / `l` | Left / down / up / right | Seek back / volume down / volume up / seek forward |
| `gg` | Focus the first video | — |
| `G` | Focus the last video | — |
| `Ctrl+D` / `Ctrl+U` | Move half a page down / up | — |

Arrow-key navigation and the original BoxTube shortcuts remain available.
The `gg` sequence is recognized only when the search input is not focused, so
typing a query containing the letter `g` is unaffected.
Run `./install i` again after pulling dotfiles updates to reapply the patch.
