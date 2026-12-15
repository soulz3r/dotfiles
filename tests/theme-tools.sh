#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
    printf 'FAIL %s\n' "$*" >&2
    exit 1
}

# Git config must parse and must never contain machine identity or credentials.
git config --file config/git/config --list >/dev/null || fail "Git config syntax"
if git config --file config/git/config --get-regexp '^(user|credential)\.' >/dev/null 2>&1; then
    fail "Git identity and credential helpers must stay out of tracked config"
fi
assert_git_color() {
    local key="$1"
    local expected="$2"
    local actual
    actual="$(git config --file config/git/config --get "$key")" ||
        fail "Git color setting is missing: $key"
    [[ "$actual" == "$expected" ]] ||
        fail "Git color setting mismatch: $key (got: $actual)"
}

assert_git_color color.branch.current "bold #D7E9C3"
assert_git_color color.branch.local "#B8E49B"
assert_git_color color.diff.meta "bold #83D9D0"
assert_git_color color.diff.frag "bold #BDA7F2"
assert_git_color color.diff.old "#E58D91"
assert_git_color color.diff.new "#91DF79"
assert_git_color color.status.changed "bold #F2AD72"
assert_git_color color.status.untracked "bold #BDA7F2"
! grep -Fq 'git config --global color.status' config/tools/git/setup.sh ||
    fail "Legacy Git setup helper must not override the managed theme"

# LazyGit is linked as a native XDG config and uses the same spectral roles.
for value in \
    'activeBorderColor:' \
    '"#B8E49B"' \
    '"#414458"' \
    '"#30384F"' \
    '"#F2AD72"' \
    '"#C6CAD8"'; do
    grep -Fq "$value" config/tools/lazygit/config/config.yml ||
        fail "LazyGit theme value missing: $value"
done
grep -Fq 'link_lazygit()' linkers/tools.sh || fail "LazyGit linker is missing"
grep -Fq 'link_lazygit || return 1' linkers/shells.sh || fail "LazyGit linker is not used by platform installers"

# btop gets its own theme file; existing btop.conf files remain user-owned.
grep -Fq 'color_theme = "Minmax-Phosphor"' config/tools/btop/config/btop.conf ||
    fail "btop first-run config must select MinMax Phosphor"
for value in \
    'theme[main_bg]="#151822"' \
    'theme[main_fg]="#C6CAD8"' \
    'theme[div_line]="#414458"' \
    'theme[cpu_box]="#83D9D0"' \
    'theme[used_end]="#E58D91"' \\
    'theme[proc_pause_bg]="#F2AD72"' \\
    'theme[followed_fg]="#B8E49B"'; do
    grep -Fq "$value" config/tools/btop/config/themes/Minmax-Phosphor.theme ||
        fail "btop theme value missing: $value"
done
grep -Fq 'link_btop()' linkers/tools.sh || fail "btop linker is missing"
grep -Fq 'link_btop || return 1' linkers/shells.sh || fail "btop linker is not used by platform installers"
grep -Fq 'if [[ "$PLATFORM" != termux ]]; then link_btop || return 1; fi' linkers/shells.sh || fail "btop config must not be installed on Termux where btop is absent"

# Hyprland and Waybar must use the same graphite/spectral palette as i3.
grep -Fq 'rgba(B8E49Bff)' config/hypr/modules/appearance.lua ||
    fail "Hyprland active border must use MinMax signature phosphor"
grep -Fq 'rgba(41445899)' config/hypr/modules/appearance.lua ||
    fail "Hyprland inactive border must use the MinMax graphite border"
for value in '#151822' '#C6CAD8' '#B8E49B' '#D7E9C3' '#91DF79' '#E58D91' '#F2AD72'; do
    grep -Fq "$value" config/waybar/style.css ||
        fail "Waybar MinMax palette value missing: $value"
done
! grep -Eiq '#(202a21|9acb78|c4e6a0|79a85b|d97968|efc477|ef9888)' config/waybar/style.css ||
    fail "Waybar still contains retired palette colors"

# All launcher surfaces must use the current palette, not the retired green theme.
! grep -Eiq '#(202a21|344b32|9acb78|d6a45d|58734a|79a85b|d97968|b6bd78|c4e6a0|efc477)' \
    config/launcher/yazi/theme.toml || fail "Launcher Yazi still contains retired theme colors"
grep -Fq "fg:#C6CAD8" config/launcher/config/fzf/theme.sh ||
    fail "Launcher FZF palette guard is stale"

printf 'PASS Git, LazyGit, Yazi, and launcher FZF theme consistency\n'
