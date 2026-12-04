if command -v cargo >/dev/null 2>&1; then
    alias c='cargo'
    alias cb='cargo build'
    alias cbr='cargo build --release'
    alias cr='cargo run'
    alias ct='cargo test'
    alias cchk='cargo check'
fi
