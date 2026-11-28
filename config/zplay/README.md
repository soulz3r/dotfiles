# zplay

A small YouTube TUI built around Bash, fzf, yt-dlp, Kitty, and mpv.

## Current workflow

1. Launch zplay directly into fzf.
2. Type in the fzf prompt; each query change triggers a debounced YouTube search.
3. Search results appear as soon as yt-dlp returns the lightweight result list.
4. In the background, zplay preloads full metadata and thumbnails for every result.
5. Moving between preloaded results displays the cached thumbnail, title, duration,
   channel, and description without making a network request.
6. Press Enter to play the selected video in mpv.

The fzf interface leaves the final terminal row outside its drawing area. zplay
prints the navigation and playback hints there in dim, centered text, so the
hints span the full terminal width instead of stopping at the results pane.

The preloader uses a small worker pool (4 concurrent downloads by default).
Set `ZPLAY_PREFETCH_WORKERS` to change the concurrency. Metadata and thumbnails
are cached locally, so revisiting a result is also immediate.

The TUI never decodes or renders video. mpv owns playback in its own window.

## Dependencies

- Bash 5
- fzf
- yt-dlp
- jq
- curl
- mpv
- Kitty (for image previews)
- tput (usually provided by ncurses)

## Run

From the dotfiles repository:

```sh
bash config/zplay/zplay
```

Search result count can be changed with `ZPLAY_RESULT_LIMIT`:

```sh
ZPLAY_RESULT_LIMIT=50 bash config/zplay/zplay
```

Prefetch concurrency can be changed with `ZPLAY_PREFETCH_WORKERS`:

```sh
ZPLAY_PREFETCH_WORKERS=6 bash config/zplay/zplay
```

Metadata and thumbnails are cached under
`$XDG_CACHE_HOME/zplay/` or `~/.cache/zplay/`. When ImageMagick (`magick` or
`convert`) is installed, preview thumbnails are normalized to a consistent
16:9 frame (center-cropped when needed). ImageMagick is optional; without it,
Kitty displays the original thumbnail scaled into the preview area.

## Current limitations

- Search is currently the only browsing screen.
- Selecting a result launches mpv directly with its YouTube URL.
- Browser-cookie selection and account-aware browsing are not implemented yet.
- History, queues, subscriptions, and persistent library are future milestones.
- Thumbnail rendering requires Kitty; other terminals still show metadata.

This is an isolated prototype. It does not modify the existing launcher,
global fzf configuration, mpv configuration, or package installation flow.
