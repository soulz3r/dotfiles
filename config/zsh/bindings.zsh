# Custom bindings for the standard Emacs-style Zsh keymap.
dotfiles_bindings() {
    bindkey -M emacs '^[[1;5C' forward-word
    bindkey -M emacs '^[[1;5D' backward-word
    bindkey -M emacs '^F' _fzf_file_no_hidden
    bindkey -M emacs '^[[A' history-substring-search-up
    bindkey -M emacs '^[[B' history-substring-search-down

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
