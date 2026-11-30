# Prefer lsd, then eza, and finally the system ls.
if command -q lsd
    abbr --add ls 'lsd --group-dirs first'
    abbr --add ll 'lsd --long --group-dirs first'
    abbr --add la 'lsd --almost-all --group-dirs first'
    abbr --add lla 'lsd --long --almost-all --group-dirs first'
    abbr --add lt 'lsd --tree --depth 2'
    abbr --add lta 'lsd --tree --all'
else if command -q eza
    abbr --add ls 'eza --group-directories-first'
    abbr --add ll 'eza --long --group-directories-first'
    abbr --add la 'eza --all --group-directories-first'
    abbr --add lla 'eza --long --all --group-directories-first'
    abbr --add lt 'eza --tree --level=2'
    abbr --add lta 'eza --tree --all'
else
    abbr --add ll 'ls -lh'
    abbr --add la 'ls -A'
    abbr --add lla 'ls -lah'
end
