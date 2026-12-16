# Keep the quote panel separate from the main system-information box.
# Calling the external Fastfetch command twice lets both configs stay independent.
fastfetch() {
    command fastfetch "$@" || return $?
    command fastfetch --config "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/quote.jsonc"
}

if [[ -o interactive ]] && command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
