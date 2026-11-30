if status is-interactive
    # Prompt.
    if command -q oh-my-posh
        oh-my-posh init fish --config "$HOME/.config/oh-my-posh/minmax-phosphor.toml" | source
    end

    # Keep the existing custom greeting.
    function fish_greeting
        printf "%s\n" \
            "███████╗ ██████╗ ██╗   ██╗██╗灵魂  " \
            "██╔════╝██╔═══██╗██║da ██║士兵  " \
            "███████╗██║no ██║██║em ██║国王  " \
            "╚════██║██║me ██║██║on ██║没了  " \
            "███████║╚██████╔╝╚██████╔╝███████╗ " \
            "╚══════╝ ╚═════╝  ╚═════╝ ╚══════╝ " | center
    end
end
