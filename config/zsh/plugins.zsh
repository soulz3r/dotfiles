# Self-managed plugins. Deja and the system syntax highlighter already
# provide autosuggestions and highlighting, so avoid duplicate engines.
ZPLUGINDIR="$ZDOTDIR/plugins"

_zsh_plugin_clone() {
    local repository="$1"
    local name="$2"
    local destination="$ZPLUGINDIR/$name"

    if [[ ! -d "$destination/.git" ]]; then
        mkdir -p "$ZPLUGINDIR"
        print -r -- "Installing Zsh plugin: $name"
        git clone --depth=1 "https://github.com/$repository.git" "$destination" || {
            print -u2 -r -- "Failed to install Zsh plugin: $name"
            return 1
        }
    fi
}

zplugin-update() {
    local plugin
    for plugin in "$ZPLUGINDIR"/*(/N); do
        [[ -d "$plugin/.git" ]] || continue
        print -r -- "Updating ${plugin:t}..."
        git -C "$plugin" pull --ff-only || return 1
    done
}

# zsh-vi-mode must load before custom keybindings.
if _zsh_plugin_clone jeffreytse zsh-vi-mode; then
    source "$ZPLUGINDIR/zsh-vi-mode/zsh-vi-mode.plugin.zsh"
fi

# History substring search is loaded after the syntax highlighter.
if _zsh_plugin_clone zsh-users zsh-history-substring-search; then
    source "$ZPLUGINDIR/zsh-history-substring-search/zsh-history-substring-search.zsh"
fi
