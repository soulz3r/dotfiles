# Custom bindings for the standard Emacs-style Zsh keymap.
dotfiles_bindings() {
    # Navigation
    bindkey -M emacs '^A' beginning-of-line
    bindkey -M emacs '^E' end-of-line
    bindkey -M emacs '^B' backward-char
    bindkey -M emacs '^F' forward-char
    bindkey -M emacs '^[b' backward-word
    bindkey -M emacs '^[f' forward-word
    bindkey -M emacs '^[a' beginning-of-buffer-or-history
    bindkey -M emacs '^[e' end-of-buffer-or-history

    # Editing
    bindkey -M emacs '^U' backward-kill-line
    bindkey -M emacs '^K' kill-line
    bindkey -M emacs '^W' backward-kill-word
    bindkey -M emacs '^[d' kill-word
    bindkey -M emacs '^H' backward-delete-char
    bindkey -M emacs '^D' delete-char-or-list

    # Undo and redo
    bindkey -M emacs '^_' undo
    bindkey -M emacs '^[/' redo

    # Transposition
    bindkey -M emacs '^X^T' transpose-chars
    bindkey -M emacs '^[t' transpose-words

    # History
    bindkey -M emacs '^P' up-line-or-history
    bindkey -M emacs '^N' down-line-or-history
    bindkey -M emacs '^[[A' history-substring-search-up
    bindkey -M emacs '^[[B' history-substring-search-down

    # Clipboard and screen
    bindkey -M emacs '^Y' yank
    bindkey -M emacs '^L' clear-screen

    # Edit current command in $EDITOR
    autoload -Uz edit-command-line
    zle -N edit-command-line
    bindkey -M emacs '^X^E' edit-command-line

    # Word navigation using Ctrl + Arrow
    bindkey -M emacs '^[[1;5C' forward-word
    bindkey -M emacs '^[[1;5D' backward-word

    # fzf integrations
    if zle -l | grep -q fzf-history-widget; then
        bindkey -M emacs '^R' fzf-history-widget
    fi

    if zle -l | grep -q fzf-file-widget; then
        bindkey -M emacs '^T' fzf-file-widget
    fi

    if zle -l | grep -q fzf-cd-widget; then
        bindkey -M emacs '^[c' fzf-cd-widget
    fi
}

dotfiles_bindings

