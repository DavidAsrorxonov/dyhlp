print_version() {
    printf 'dyhlp %s\n' "$VERSION"
}

print_help() {
    cat <<'EOF'
    dyhlp - Don't You Hide, Little Port.

    Identify local development servers and their listening TCP ports.

    USAGE
        dyhlp [OPTIONS]
    
    OPTIONS
        --list            List development servers without prompting
        --port <port>     Inspect listeners on a specific port 
        --all             Show all visible TCP listeners
        --sort <key>      Sort by port, memory or uptime
        --help            Show this help message
        --version         Show the current version

    EXAMPLES
        dyhlp
        dyhlp --list
        dyhlp --port 3000
        dyhlp --all
        dyhlp --sort memory
        dyhlp --list --sort uptime
EOF
}