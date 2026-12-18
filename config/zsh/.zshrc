# ==========================================
# Completion
# ==========================================

zstyle ':completion:*' completer _expand _complete _ignored _approximate
zstyle ':completion:*' expand prefix suffix
zstyle ':completion:*' file-sort name
zstyle ':completion:*' group-name ''
zstyle ':completion:*' ignore-parents parent pwd ..
zstyle ':completion:*' insert-unambiguous true
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' list-prompt '%SAt %p: Hit TAB for more, or the character to insert%s'
zstyle ':completion:*' list-suffixes true
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]} r:|[._-]=** r:|=**'
zstyle ':completion:*' menu select=long
zstyle ':completion:*' original true
zstyle ':completion:*' preserve-prefix '//[^/]##/'
zstyle ':completion:*' select-prompt '%SScrolling active: current selection at %p%s'
zstyle ':completion:*' squeeze-slashes true
zstyle ':completion:*' use-compctl false

autoload -Uz compinit
mkdir -p "$ZSH_CACHE_DIR"
compinit -d "$ZSH_CACHE_DIR/zcompdump"
_comp_options+=(globdots)

# ==========================================
# History
# ==========================================

HISTFILE="$ZSH_STATE_DIR/history"
HISTSIZE=100000
SAVEHIST=100000

setopt autocd extendedglob notify
setopt share_history hist_ignore_dups hist_expire_dups_first hist_find_no_dups
setopt hist_reduce_blanks hist_ignore_space hist_verify extended_history
setopt numeric_glob_sort no_beep

[[ -n "$TTY" ]] && export GPG_TTY="$TTY"

# ==========================================
# Shared CLI tools
# ==========================================

DOTFILES_TOOLS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/tools"
if [[ -d "$DOTFILES_TOOLS_DIR" ]]; then
    for module in "$DOTFILES_TOOLS_DIR"/*/shared.sh(N); do
        source "$module"
    done
    for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N); do
        source "$module"
    done
fi
unset DOTFILES_TOOLS_DIR

# Deja replaces zsh-autosuggestions. Keep Deja's native keybindings.
if [[ -r "$HOME/.local/share/deja/init.zsh" ]]; then
    source "$HOME/.local/share/deja/init.zsh"
elif command -v deja >/dev/null 2>&1; then
    eval "$(deja init zsh)"
fi

source "$ZDOTDIR/plugins.zsh"
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"

# Use standard Emacs-style line editing, regardless of plugin/local settings.
bindkey -e
source "$ZDOTDIR/bindings.zsh"
dotfiles_bindings

# FZF completion: Ctrl+N (the terminal sends Ctrl+. as the same control code).
# The fzf Zsh integration is loaded by config/tools/fzf/zsh.zsh.
# Its native widget expects the ** trigger, so insert it before invoking the widget.
if (( $+widgets[fzf-completion] )); then
    _dotfiles_fzf_completion() {
        [[ $LBUFFER == *"**" ]] || LBUFFER+="**"
        zle fzf-completion
    }
    zle -N _dotfiles_fzf_completion
    bindkey -M emacs '^N' _dotfiles_fzf_completion
fi

# zsh-syntax-highlighting must be loaded after all other plugins and widgets.
for highlighter in \
    /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    "$ZPLUGINDIR/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"; do
    if [[ -r "$highlighter" ]]; then
        source "$highlighter"
        break
    fi
done

# Load history search after syntax highlighting, as its upstream recommends.
if [[ -r "$ZPLUGINDIR/zsh-history-substring-search/zsh-history-substring-search.zsh" ]]; then
    source "$ZPLUGINDIR/zsh-history-substring-search/zsh-history-substring-search.zsh"
fi

# Automatic tmux for VTE terminals. Avoid nested and SSH sessions.
if [[ -o interactive && -n ${VTE_VERSION:-} && -z ${TMUX:-} && -z ${SSH_TTY:-} && -t 0 && -t 1 ]] &&
    command -v tmux >/dev/null 2>&1; then
    exec tmux new-session -A -s main
fi
