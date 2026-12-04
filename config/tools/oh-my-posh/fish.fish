set -gx VIRTUAL_ENV_DISABLE_PROMPT 1
if status is-interactive; and command -q oh-my-posh
    oh-my-posh init fish --config "$XDG_CONFIG_HOME/oh-my-posh/minmax-phosphor.toml" | source
end
