SOCKET_PIDS=()
SOCKET_COMMANDS=()
SOCKET_OWNERS=()
SOCKET_FDS=()
SOCKET_PORTS=()

reset_listeners() {
    SOCKET_PIDS=()
    SOCKET_COMMANDS=()
    SOCKET_OWNERS=()
    SOCKET_FDS=()
    SOCKET_PORTS=()
}

parse_listeners() {
    local line tag value i # added `i` as index of the records that will be stored
    local pid="" command="" owner="" fd="" port=""

    reset_listeners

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

                if [[ ! "$pid" =~ ^[1-9][0-9]*$ || -z "$fd" || "$value" != *:* ]] || ! validate_port "$port"; then
                    printf 'Error: Invalid listener record.\n' >&2
                    return 1
                fi

                i="${#SOCKET_PIDS[@]}"
                
                SOCKET_PIDS[i]="$pid"
                SOCKET_COMMANDS[i]="$command"
                SOCKET_OWNERS[i]="$owner"
                SOCKET_FDS[i]="$fd"
                SOCKET_PORTS[i]="${BASH_REMATCH[1]}"
                ;;

                printf 'PID=%q COMMAND=%q UID=%q FD=%q PORT=%q\n' \
                "$pid" "$command" "$owner" "$fd" "$port"
                ;;
        esac
    done
}

print_sockets() {
    local i

    for i in "${!SOCKET_PIDS[@]}"; do
        printf '[%d] PID=%q COMMAND=%q UID=%q FD=%q PORT=%q\n' \
            "$i" \
            "${SOCKET_PIDS[i]}" \
            "${SOCKET_COMMANDS[i]}" \
            "${SOCKET_OWNERS[i]}" \
            "${SOCKET_FDS[i]}" \
            "${SOCKET_PORTS[i]}"
    done
}