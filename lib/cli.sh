MODE="dev"
PORT=""
READ_ONLY=0
SORT_KEY=""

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
    --list          List development servers without prompting
    --port <port>   Inspect listeners on a specific port
    --all           Show all visible TCP listeners
    --sort <key>    Sort by port, memory or uptime
    --help          Show this help message
    --version       Show the current version

EXAMPLES
    dyhlp
    dyhlp --list
    dyhlp --port 3000
    dyhlp --all
    dyhlp --sort memory
    dyhlp --list --sort uptime
EOF
}

validate_port() {
    if [[ ! "$1" =~ ^0*([1-9][0-9]{0,4})$ ]]; then
        return 1
    fi

    if [[ "${BASH_REMATCH[1]}" -gt 65535 ]]; then
        return 1
    fi

    return 0
}

parse_args() {
    local info_mode=""

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --help)
                info_mode="help"
                return 0
                ;;
            
            --version)
                info_mode="version"
                return 0
                ;;
            
            --list)
                READ_ONLY=1
                shift
                ;;

            --all)
                MODE="all"
                READ_ONLY=1
                shift
                ;;

            --port)
                if [[ $# -lt 2 || -z "$2" || "$2" == -* ]]; then
                    printf 'Error: --port requires a value.\n' >&2
                    return 2
                fi

                if [[ -n "$PORT" ]]; then
                    printf 'Error: --port cannot be specified twice.\n' >&2
                    return 2
                fi

                if ! validate_port "$2"; then
                    printf 'Error: Port must be a decimal number from 1 to 65535.\n' >&2
                    return 2
                fi

                PORT="${BASH_REMATCH[1]}"
                READ_ONLY=1
                shift 2
                ;;

            --sort)
                if [[ $# -lt 2 || -z "$2" || "$2" == -* ]]; then
                    printf 'Error: --sort requires a value.\n' >&2
                    return 2
                fi

                if [[ -n "$SORT_KEY" ]]; then
                    printf 'Error: --sort cannot be specified twice.\n' >&2
                    return 2
                fi

                case "$2" in
                    port|memory|uptime)
                        SORT_KEY="$2"
                        ;;
                    *)
                        printf 'Error: Only port, memory or uptime sort keys are acceptable for now.\n' >&2
                        return 2
                        ;;
                esac

                shift 2
                ;;

            *)
                printf 'Error: Unknown argument: %s\n' "$1" >&2
                return 2
                ;;
        esac
    done

    if [[ "$MODE" == "all" && -n "$PORT" ]]; then
        printf 'Error: --all and --port cannot be used together.\n' >&2
        return 2
    fi

    if [[ -n "$PORT" ]]; then
        MODE="port"
    fi

    if [[ -z "$SORT_KEY" ]]; then
        SORT_KEY="port"
    fi

    if [[ -n "$info_mode" ]]; then
        MODE="$info_mode"
    fi

    return 0
}