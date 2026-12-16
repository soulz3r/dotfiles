# Self-managed plugins. Prefer Deja and system packages, with portable
# plugin fallbacks for platforms where those tools are not packaged.
# Keep downloaded plugins out of the dotfiles checkout.

# Ctrl-G is the insert-mode Escape key when zsh-vi-mode is enabled locally.
ZVM_VI_INSERT_ESCAPE_BINDKEY='^G'
ZPLUGINDIR="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins"

# Migrate plugin checkouts created by older versions under the linked ZDOTDIR.
_ZSH_LEGACY_PLUGIN_DIR="$ZDOTDIR/plugins"
if [[ -d "$_ZSH_LEGACY_PLUGIN_DIR" ]]; then
    mkdir -p "$ZPLUGINDIR"
    for _plugin in "$_ZSH_LEGACY_PLUGIN_DIR"/*(/N); do
        _plugin_name="${_plugin:t}"
        if [[ ! -e "$ZPLUGINDIR/$_plugin_name" ]]; then
            mv -- "$_plugin" "$ZPLUGINDIR/$_plugin_name" || \
                print -u2 -r -- "Could not migrate Zsh plugin: $_plugin_name"
        fi
    done
    rmdir "$_ZSH_LEGACY_PLUGIN_DIR" 2>/dev/null
fi
unset _ZSH_LEGACY_PLUGIN_DIR _plugin _plugin_name

_zsh_plugin_clone() {
    local repository="$1"
    local name="$2"
    local destination="$ZPLUGINDIR/$name"

    if [[ ! -d "$destination/.git" ]]; then
        mkdir -p "$ZPLUGINDIR" || return 1
        print -r -- "Installing Zsh plugin: $name"
        git clone --depth=1 "https://github.com/$repository.git" "$destination" || {
            print -u2 -r -- "Failed to install Zsh plugin: $name"
            return 1
        }
    fi
}

# Install or update plugins explicitly. Shell startup never performs network
# operations, so opening a terminal stays fast and works offline.
zplugin-install() {
    _zsh_plugin_clone zsh-users/zsh-history-substring-search zsh-history-substring-search || return 1

    if [[ ! -r /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh &&
          ! -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh &&
          ! -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
        _zsh_plugin_clone zsh-users/zsh-syntax-highlighting zsh-syntax-highlighting || return 1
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

# Deja is the only autosuggestion engine. Its binary and init script are
# installed by the dotfiles installer; never load zsh-autosuggestions here.

# History substring search works with the standard Emacs keymap when installed.
if [[ -r "$ZPLUGINDIR/zsh-history-substring-search/zsh-history-substring-search.zsh" ]]; then
    source "$ZPLUGINDIR/zsh-history-substring-search/zsh-history-substring-search.zsh"
fi
