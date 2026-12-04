if command -q docker
    function dai --description "Start the local AI Docker Compose services"
        docker compose -f "$HOME/Projects/freellmapi/docker-compose.yml" up -d
    end
end
