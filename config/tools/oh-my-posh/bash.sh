export VIRTUAL_ENV_DISABLE_PROMPT=1
if command -v oh-my-posh >/dev/null 2>&1; then
    eval "$(oh-my-posh init bash --config "$XDG_CONFIG_HOME/oh-my-posh/minmax-phosphor.toml")"
fi
