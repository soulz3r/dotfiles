if command -q fd
    abbr --add fdh 'fd --hidden'
    abbr --add fda 'fd --hidden --no-ignore'
    abbr --add fdi 'fd --type=f'
    abbr --add fdd 'fd --type=d'
end
