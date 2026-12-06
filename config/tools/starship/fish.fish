set -gx VIRTUAL_ENV_DISABLE_PROMPT 1

if status is-interactive; and command -q starship
    starship init fish | source
end
