# Self-managed plugins. Prefer Deja and system packages, with portable
# plugin fallbacks for platforms where those tools are not packaged.
# Keep downloaded plugins out of the dotfiles checkout.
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

# Deja is preferred; use zsh-autosuggestions when Deja is not installed.
if [[ ! -r "$HOME/.local/share/deja/init.zsh" ]] && ! command -v deja >/dev/null 2>&1; then
    if _zsh_plugin_clone zsh-users/zsh-autosuggestions zsh-autosuggestions; then
        source "$ZPLUGINDIR/zsh-autosuggestions/zsh-autosuggestions.zsh"
    fi
fi

# History search is loaded before zsh-vi-mode initializes its keymaps.
if _zsh_plugin_clone zsh-users/zsh-history-substring-search zsh-history-substring-search; then
    source "$ZPLUGINDIR/zsh-history-substring-search/zsh-history-substring-search.zsh"
fi

# Clone a syntax highlighter only when no system copy is available.
if [[ ! -r /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh &&
      ! -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh &&
      ! -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    _zsh_plugin_clone zsh-users/zsh-syntax-highlighting zsh-syntax-highlighting
fi

# Configure vi mode before sourcing the plugin.
zvm_config() {
    ZVM_VI_INSERT_ESCAPE_BINDKEY='^G'
    ZVM_INSERT_MODE_CURSOR=$ZVM_CURSOR_BEAM
    ZVM_NORMAL_MODE_CURSOR=$ZVM_CURSOR_BLOCK
    ZVM_VISUAL_MODE_CURSOR=$ZVM_CURSOR_BLOCK
    ZVM_VI_HIGHLIGHT_BACKGROUND=none
    ZVM_VI_HIGHLIGHT_FOREGROUND=none
    ZVM_VI_HIGHLIGHT_EXTRASTYLE=none
}

if _zsh_plugin_clone jeffreytse/zsh-vi-mode zsh-vi-mode; then
    source "$ZPLUGINDIR/zsh-vi-mode/zsh-vi-mode.plugin.zsh"
fi
