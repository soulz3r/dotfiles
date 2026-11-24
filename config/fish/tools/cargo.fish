if command -q cargo
    abbr --add c cargo
    abbr --add cb 'cargo build'
    abbr --add cbr 'cargo build --release'
    abbr --add cr 'cargo run'
    abbr --add ct 'cargo test'
    abbr --add cchk 'cargo check'
end
