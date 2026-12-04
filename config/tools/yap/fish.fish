# Prefer YAP from PATH, with the existing local build as a fallback.
if command -q yap
    abbr --add y yap
else if test -x "$PROJECTS_DIR/yap/bin/yap"
    abbr --add yap "$PROJECTS_DIR/yap/bin/yap"
    abbr --add y "$PROJECTS_DIR/yap/bin/yap"
end
