# zplay

A small YouTube TUI prototype built around Bash, fzf, yt-dlp, Kitty, and mpv.

The first milestone deliberately stays narrow:

1. Ask for a YouTube search query.
2. Use yt-dlp to retrieve a batch of video metadata.
3. Show the results in fzf.
4. Render the selected video's thumbnail in fzf's preview pane using Kitty's
   graphics protocol.
5. Launch the selected YouTube URL in mpv.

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

Thumbnails are cached under `$XDG_CACHE_HOME/zplay/thumbnails` or
`~/.cache/zplay/thumbnails`.

## Current limitations

- Search is the only implemented browsing screen.
- Selecting a result launches mpv directly with its YouTube URL.
- Browser-cookie selection and account-aware browsing are not implemented yet.
- History, queues, subscriptions, settings, and persistent library are future
  milestones.
- The preview requires Kitty. Other terminals still get the video metadata.

This is an isolated prototype. It does not modify the existing launcher,
global fzf configuration, mpv configuration, or package installation flow.
