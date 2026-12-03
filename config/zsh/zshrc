# ==========================================
# Zsh Completion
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
compinit

# ==========================================
# History
# ==========================================

HISTFILE="$HOME/.config/zsh/histfile"
HISTSIZE=10000
SAVEHIST=10000

# ==========================================
# Shell Options & Keybindings
# ==========================================

setopt autocd extendedglob notify
bindkey -e

# ==========================================
# FreeBSD Toolchain
# ==========================================

export PATH="/usr/local/llvm19/bin:$PATH"

# ==========================================
# Shared Shell Configuration
# ==========================================

SHELL_CONFIG="$HOME/Projects/dotfiles/config/bash"

source "$SHELL_CONFIG/essential"
source "$SHELL_CONFIG/visuals"
source "$SHELL_CONFIG/fzf"
source "$SHELL_CONFIG/git/init"
source "$SHELL_CONFIG/termux"
source "$SHELL_CONFIG/functions"

unset SHELL_CONFIG
