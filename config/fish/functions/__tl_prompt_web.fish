# The web page for a remote URL: https for scp-style and ssh remotes, no user, no .git.
function __tl_prompt_web -a url
    test -n "$url"; or return 1
    set url (string replace -r '\.git/?$' '' -- $url)
    set url (string replace -r '^[^@/]+@([^:/]+):' 'https://$1/' -- $url)
    set url (string replace -r '^(?:ssh|git|https?)://(?:[^@/]+@)?([^/:]+)(?::\d+)?/' 'https://$1/' -- $url)
    string match -rq '^https://[^/]+/.' -- $url; or return 1
    printf '%s' $url
end
