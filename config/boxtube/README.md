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

## Zen Browser cookies

Cookies are used for personalized tabs (Home/subscriptions, History, Liked,
Watch Later, and Playlists). They are not required for public search or ordinary
video playback.

1. Log into YouTube in Zen.
2. Close Zen completely before exporting, so its SQLite cookie database is not
   being written while yt-dlp reads it.
3. Locate the active profile's `cookies.sqlite`:

   ```bash
   find "${XDG_CONFIG_HOME:-$HOME/.config}/zen" -name cookies.sqlite -type f
   ```

4. Export to BoxTube's expected Netscape cookie-file path. Replace the profile
   directory below with the directory that contains `cookies.sqlite`:

   ```bash
   umask 077
   BOXTUBE_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/boxtube"
   CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
   mkdir -p "$CONFIG_HOME/boxtube"
   "$BOXTUBE_HOME/.venv/bin/yt-dlp" \
     --cookies-from-browser "firefox:$CONFIG_HOME/zen/PROFILE_DIRECTORY" \
     --cookies "$CONFIG_HOME/boxtube/cookies.txt" \
     "https://www.youtube.com/"
   chmod 600 "$CONFIG_HOME/boxtube/cookies.txt"
   ```

The URL is required even when the goal is to export cookies. Never put the
resulting file in this repository, upload it, or share its contents. It grants
access to your YouTube session.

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
