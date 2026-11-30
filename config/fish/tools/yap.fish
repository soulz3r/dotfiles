# Prefer YAP from PATH, with the existing local build as a fallback.
if command -q yap
    abbr --add y yap
else if test -x "$HOME/projects/yap/bin/yap"
    abbr --add yap "$HOME/projects/yap/bin/yap"
    abbr --add y "$HOME/projects/yap/bin/yap"
end
