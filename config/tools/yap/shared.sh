if command -v yap >/dev/null 2>&1; then
    alias y='yap'
elif [ -x "${PROJECTS_DIR:-$HOME/Projects}/yap/bin/yap" ]; then
    alias yap="${PROJECTS_DIR:-$HOME/Projects}/yap/bin/yap"
    alias y="${PROJECTS_DIR:-$HOME/Projects}/yap/bin/yap"
fi
