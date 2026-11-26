# Termux

This directory contains settings for the Android Termux app.

## Colors

`colors.properties` mirrors the ANSI palette in
`../theme/hackerman/colors.toml`. The installer links it to
`~/.termux/colors.properties` and reloads settings when
`termux-reload-settings` is available.

## Display settings

`termux.properties.example` is an optional example, not an automatically
linked file. Merge its settings into `~/.termux/termux.properties` rather
than replacing the file, because users often keep custom extra-key layouts
and keyboard settings there. Run `termux-reload-settings` after editing.

## Fastfetch

The Termux Fastfetch profile uses Chafa for a text-rendered logo instead of
the Kitty graphics protocol. Chafa and ImageMagick are installed by the
Termux package list.
