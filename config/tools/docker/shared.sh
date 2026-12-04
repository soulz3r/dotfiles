#!/usr/bin/env sh

# Docker Compose: start AI services.
dai() {
    docker compose -f "$HOME/Projects/freellmapi/docker-compose.yml" up -d
}
