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
setopt share_history
setopt hist_ignore_dups
setopt hist_expire_dups_first
setopt hist_find_no_dups
setopt hist_reduce_blanks
setopt hist_ignore_space
setopt hist_verify
setopt extended_history
setopt numeric_glob_sort
setopt no_beep

# GPG pinentry needs the current interactive terminal.
[[ -n "$TTY" ]] && export GPG_TTY="$TTY"

# ==========================================
# Shared shell configuration
# ==========================================

SHELL_CONFIG="$HOME/.config/bash"
source "$SHELL_CONFIG/essential"
source "$SHELL_CONFIG/visuals"
source "$SHELL_CONFIG/fzf"
source "$SHELL_CONFIG/git/init"
source "$SHELL_CONFIG/termux"
source "$SHELL_CONFIG/functions"
unset SHELL_CONFIG

# Existing Deja suggestions are retained instead of adding a second
# autosuggestion engine.
if [[ -r "$HOME/.local/share/deja/init.zsh" ]]; then
    source "$HOME/.local/share/deja/init.zsh"
elif command -v deja >/dev/null 2>&1; then
    eval "$(deja init zsh)"
fi
export DEJA_ACCEPT_KEY=^Y
export DEJA_CYCLE_KEY=^N
export DEJA_CYCLE_FUZZY=
export DEJA_CYCLE_FUZZY_BACK_KEY=
export DEJA_TOGGLE_EMPTY_KEY=


# Upstream-style modular configuration, adapted to existing tools.
source "$ZDOTDIR/fzf.zsh"
source "$ZDOTDIR/aliases.zsh"
source "$ZDOTDIR/plugins.zsh"

# Load the system highlighter after zsh-vi-mode has initialized.
if [[ -r /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    source /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

# History substring search must load after the syntax highlighter.
if [[ -r "$ZDOTDIR/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh" ]]; then
    source "$ZDOTDIR/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh"
fi

source "$ZDOTDIR/bindings.zsh"
source "$ZDOTDIR/prompt.zsh"

# Optional machine-local settings.
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"

# Automatic tmux for XFCE Terminal / VTE. Avoid nested and SSH sessions.
if [[ -o interactive && -n ${VTE_VERSION:-} && -z ${TMUX:-} && -z ${SSH_TTY:-} && -t 0 && -t 1 ]] &&
    command -v tmux >/dev/null 2>&1; then
    exec tmux new-session -A -s main
fi
