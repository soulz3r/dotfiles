if command -q bat
    abbr --add cat bat
    abbr --add catp 'bat --style=plain'
    abbr --add catn 'bat --style=numbers'
else if command -q batcat
    abbr --add cat batcat
    abbr --add catp 'batcat --style=plain'
    abbr --add catn 'batcat --style=numbers'
end
