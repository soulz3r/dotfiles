if command -q rg
    abbr --add grep rg
    abbr --add rgi 'rg --ignore-case'
    abbr --add rga 'rg --hidden --no-ignore'
    abbr --add rgf 'rg --files'
end
