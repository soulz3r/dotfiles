# PipePlay

PipePlay is installed from the upstream repository at
`https://github.com/nvsupr/PipePlay` into
`${XDG_DATA_HOME:-~/.local/share}/pipeplay`.

The installer creates `pipeplay`, `pplay`, and `ppy` links in
`~/.local/bin`. It requires Bash, mpv, yt-dlp, jq, and fzf.

## Playback

PipePlay uses mpv's native video output instead of rendering video frames
inside Kitty. The terminal handles search and playlist navigation; mpv owns
video decoding and display in its own window.

## Performance defaults

The installer copies `config.sh` to
`${XDG_CONFIG_HOME:-~/.config}/yt/config.sh` only if the user does not
already have a config there.

- `DEFAULT_QUALITY=720`: appropriate for a 1366x768 display.
- `HWDEC_MODE="auto"`: let mpv select an available hardware decoder.
- `VO_CHAIN="gpu,x11"`: prefer mpv's GPU output, with X11 fallback.
- `DECODE_THREADS=4`: allow more decode threads than the upstream old-hardware default.
- `MAX_FPS=30`: select source formats at or below 30 FPS. This is a source
  format filter, not an mpv display-frame limiter.

Change the copied user config rather than editing the upstream checkout.
