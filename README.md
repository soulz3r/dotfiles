# dotfiles

My cross-platform dotfiles.

## Theme

**Hackerman** is the default visual palette for the repository, based on Omarchy's official theme.

The canonical palette lives in `config/theme/hackerman/colors.toml`. Kitty, Hyprland window borders, CLIamp, and Fastfetch use the Hackerman colors. The palette source and reference are documented in that file.

## Launcher

A Kitty-based launcher with a regular mode and a Hyprland floating-popup mode. Yazi can also send files to GUI apps through the popup launcher.

- **Regular Zen:** uses the normal Zen profile and browser session.
- **Popup Zen:** opens in a private window with a separate profile at `~/.local/share/zen-popup-profile`. It stays isolated from the regular Zen profile, cookies, and session.
- **Other GUI apps:** launch through their desktop entries in the same floating-popup flow.
