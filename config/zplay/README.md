# zplay

A small YouTube TUI prototype built around Bash, fzf, yt-dlp, Kitty, and mpv.

## Current workflow

1. Launch zplay directly into fzf.
2. Type in the fzf prompt; each query change triggers a debounced YouTube search.
3. Browse matching videos while the preview pane loads the selected video's
   thumbnail, title, channel, duration, and description.
4. Press Enter to play the selected video in mpv.

The preview metadata is fetched on demand and cached locally. Search results are
refreshed as the query changes, with a short debounce to avoid launching a
request for every keystroke.

The TUI never decodes or renders video. mpv owns playback in its own window.

## Dependencies

- Bash 5
- fzf 0.43 or newer
- yt-dlp
- jq
- curl
- mpv
- Kitty (for image previews)

## Run

From the dotfiles repository:

```sh
bash config/zplay/zplay
```

Search result count can be changed with `ZPLAY_RESULT_LIMIT`:

```sh
ZPLAY_RESULT_LIMIT=50 bash config/zplay/zplay
```

Metadata and thumbnails are cached under
`$XDG_CACHE_HOME/zplay/` or `~/.cache/zplay/`.

## Current limitations

- Search is currently the only browsing screen.
- Selecting a result launches mpv directly with its YouTube URL.
- Browser-cookie selection and account-aware browsing are not implemented yet.
- History, queues, subscriptions, and persistent library are future milestones.
- Thumbnail rendering requires Kitty; other terminals still show metadata.

This is an isolated prototype. It does not modify the existing launcher,
global fzf configuration, mpv configuration, or package installation flow.
