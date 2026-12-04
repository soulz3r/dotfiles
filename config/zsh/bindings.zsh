# This hook is defined before zsh-vi-mode is sourced.
# zsh-vi-mode runs it after replacing its keymaps.
zvm_after_init() {
    bindkey '^[[1;5C' forward-word
    bindkey '^[[1;5D' backward-word
    bindkey '^F' _fzf_file_no_hidden
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down

    if zle -l | grep -q fzf-history-widget; then
        bindkey -M viins '^R' fzf-history-widget
    fi
}
