if command -q zoxide
    # Make cd use zoxide's ranking while preserving normal path navigation.
    # z and zi remain available as explicit directory-jump commands.
    zoxide init --cmd cd fish | source
end
