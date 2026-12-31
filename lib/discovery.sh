SOCKET_PIDS=()
SOCKET_COMMANDS=()
SOCKET_OWNERS=()
SOCKET_FDS=()
SOCKET_PORTS=()

parse_listeners() {
    local line tag value
    local pid="" command="" owner="" fd="" port=""

    while IFS= read -r line; do
        tag="${line:0:1}"
        value="${line:1}"

        case "$tag" in
            p)
                pid="$value"
                command=""
                owner=""
                fd=""
                ;;
            c)
                command="$value"
                ;;
            u)
                owner="$value"
                ;;
            f)
                fd="$value"
                ;;
            n)
                port="${value##*:}"

                printf 'PID=%q COMMAND=%q UID=%q FD=%q PORT=%q\n' \
                "$pid" "$command" "$owner" "$fd" "$port"
                ;;
        esac
    done
}