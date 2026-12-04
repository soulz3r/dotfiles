# zplay

The fzf interface and preview use the Minmax Phosphor palette: phosphor-green text, a muted green selection surface, amber section accents, and red reserved for errors.

A small YouTube TUI built around Bash, fzf, yt-dlp, Kitty, and mpv.

## Current workflow

1. Launch zplay directly into fzf.
2. Type in the fzf prompt; each query change triggers a debounced YouTube search.
3. Search results appear as soon as yt-dlp returns the lightweight result list.
4. In the background, zplay preloads full metadata and thumbnails for every result.
5. Moving between preloaded results displays the cached thumbnail, title, duration,
   channel, and description without making a network request.
6. Press Enter to suspend the fzf interface and play the selected video inside the
   same Kitty terminal window using mpv's Kitty graphics output. The preview pane
uses 65% of the terminal width; the result menu uses the remaining 35%.
7. When mpv exits, fzf resumes with the same query and selection. The search session
   remains alive until you quit fzf.

The fzf interface leaves the final terminal row outside its drawing area. A small
background painter keeps the navigation and playback hints visible there in dim,
centered text across the full terminal width. The painter is paused during playback
so it cannot overwrite mpv's video frames.

The preloader uses a small worker pool (4 concurrent downloads by default).
Set `ZPLAY_PREFETCH_WORKERS` to change the concurrency. Metadata and thumbnails
are cached locally, so revisiting a result is also immediate.

The TUI never decodes or renders video. mpv handles playback and sends video frames
to Kitty through its native graphics protocol. zplay checks that the installed mpv
build exposes `--vo=kitty`; if it does not, playback is skipped and the search
interface returns.

## Dependencies

- Bash 5
- fzf
- yt-dlp
- jq
- curl
- mpv built with Kitty video-output support (`--vo=kitty`)
- Kitty (for image previews and in-terminal video)
- tput (usually provided by ncurses)
- ImageMagick (optional, for normalized 16:9 thumbnails)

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
- Browser-cookie selection and account-aware browsing are not implemented yet.
- History, queues, subscriptions, and persistent library are future milestones.
- Thumbnail rendering requires Kitty; other terminals still show metadata.

This is an isolated prototype. It reads the shared Minmax FZF defaults for its
own child process, but does not modify the user's global FZF configuration,
the existing launcher, mpv configuration, or package installation flow.
