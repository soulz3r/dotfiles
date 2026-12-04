#!/usr/bin/env sh

if command -v docker >/dev/null 2>&1; then
    # Start the user's local AI services.
    dai() {
        docker compose -f "${PROJECTS_DIR:-$HOME/Projects}/freellmapi/docker-compose.yml" up -d
    }
fi
