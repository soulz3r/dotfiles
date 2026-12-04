if command -q docker
    function dai --description "Start the local AI Docker Compose services"
        docker compose -f "$PROJECTS_DIR/freellmapi/docker-compose.yml" up -d
    end
end
