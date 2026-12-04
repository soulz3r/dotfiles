# This hook is defined before zsh-vi-mode is sourced.
# zsh-vi-mode runs it after replacing its keymaps.
zvm_after_init() {
    bindkey -M viins '^[[1;5C' forward-word
    bindkey -M viins '^[[1;5D' backward-word
    bindkey -M viins '^F' _fzf_file_no_hidden
    bindkey -M viins '^[[A' history-substring-search-up
    bindkey -M viins '^[[B' history-substring-search-down

    if zle -l | grep -q fzf-history-widget; then
        bindkey -M viins '^R' fzf-history-widget
    fi
    if zle -l | grep -q fzf-file-widget; then
        bindkey -M viins '^T' fzf-file-widget
    fi
    if zle -l | grep -q fzf-cd-widget; then
        bindkey -M viins '^[c' fzf-cd-widget
    fi
}
