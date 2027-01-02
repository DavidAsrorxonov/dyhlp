SOCKET_PIDS=()
SOCKET_COMMANDS=()
SOCKET_OWNERS=()
SOCKET_FDS=()
SOCKET_PORTS=()

PROCESS_PIDS=()
PROCESS_COMMANDS=()
PROCESS_OWNERS=()
PROCESS_PORTS=()

reset_listeners() {
    reset_groups

    SOCKET_PIDS=()
    SOCKET_COMMANDS=()
    SOCKET_OWNERS=()
    SOCKET_FDS=()
    SOCKET_PORTS=()
}

reset_groups() {
    PROCESS_PIDS=()
    PROCESS_COMMANDS=()
    PROCESS_OWNERS=()
    PROCESS_PORTS=()
}

capture_listeners() (
    local temp_dir output status

    umask 077

    temp_dir="$(/usr/bin/mktemp -d /tmp/dyhlp.XXXXXXXX)" || {
        printf 'Error: Cannot create temporary directory.\n' >&2
        exit 1
    }

    trap '/bin/rm -f "$temp_dir/errors";/bin/rmdir "$temp_dir"' EXIT

    output="$(/usr/sbin/lsof -nP -iTCP -sTCP:LISTEN -Fpcufn \
    2>"$temp_dir/errors")"

    status=$?

    if [[ ! -f "$temp_dir/errors" || -s "$temp_dir/errors" ]]; then
        printf 'Error: lsof reported incomplete or failed discovery.\n' >&2
        exit 1
    fi

    if [[ "$status" -eq 1 && -z "$output" ]]; then
        exit 0
    fi

    if [[ "$status" -ne 0 ]]; then
        printf 'Error: lsof exited with status %d.\n' "$status" >&2
        exit 1
    fi

    if [[ -n "$output" ]]; then
        printf '%s\n' "$output"
    fi
)

parse_listeners() {
    local line tag value i # added `i` as index of the records that will be stored
    local pid="" command="" owner="" fd="" port=""
    local state="start"

    reset_listeners

    while IFS= read -r line; do
        tag="${line:0:1}"
        value="${line:1}"

        case "$state:$tag" in
            start:p|done:p)
                pid="$value"
                command=""
                owner=""
                fd=""
                state="process"
                ;;
            process:c)
                command="$value"
                ;;
            process:u)
                owner="$value"
                ;;
            process:f|done:f)
                fd="$value"
                state="file"
                ;;
            file:n)
                port="${value##*:}"

                if [[ ! "$pid" =~ ^[1-9][0-9]*$ || -z "$fd" || "$value" != *:* ]] ||
                    ! validate_port "$port"; then
                    printf 'Error: Invalid listener record.\n' >&2
                    return 1
                fi

                i="${#SOCKET_PIDS[@]}"

                SOCKET_PIDS[i]="$pid"
                SOCKET_COMMANDS[i]="$command"
                SOCKET_OWNERS[i]="$owner"
                SOCKET_FDS[i]="$fd"
                SOCKET_PORTS[i]="${BASH_REMATCH[1]}"

                state="done"
                ;;
            *)
                printf 'Error: Unexpected listener field sequence.\n' >&2
                return 1
                ;;
        esac
    done

    if [[ "$state" != "start" && "$state" != "done" ]]; then
        printf 'Error: Incomplete listener record.\n' >&2
        return 1
    fi

    return 0
}

sorted_socket_keys() (
    local i 
    set -o pipefail

    for i in "${!SOCKET_PIDS[@]}"; do
        printf '%s %s %s\n' \
            "${SOCKET_PIDS[i]}" \
            "${SOCKET_PORTS[i]}" \
            "$i"
    done | LC_ALL=C /usr/bin/sort -k1,1n -k2,2n -k3,3n
)

group_listeners() {
    local keys pid port i row
    local last_pid="" last_port=""

    reset_groups

    if [[ ${#SOCKET_PIDS[@]} -eq 0 ]]; then
        return 0
    fi

    keys="$(sorted_socket_keys)" || {
        printf 'Error: Could not sort listener records.\n' >&2
        return 1
    }

    while read -r pid port i; do
        if [[ "$pid" != "$last_pid" ]]; then
            row="${#PROCESS_PIDS[@]}"
            PROCESS_PIDS[row]="$pid"

            PROCESS_COMMANDS[row]="${SOCKET_COMMANDS[i]}"
            PROCESS_OWNERS[row]="${SOCKET_OWNERS[i]}"
            PROCESS_PORTS[row]="$port"
        elif [[ "$port" != "$last_port" ]]; then
            PROCESS_PORTS[row]+=",$port"
        fi

        last_pid="$pid"
        last_port="$port"
    done <<< "$keys"
}

discover_listeners() {
    local snapshot

    reset_listeners

    if ! snapshot="$(capture_listeners)"; then
        READ_ONLY=1
        return 1
    fi

    if [[ -z "$snapshot" ]]; then
        return 0
    fi

    if ! parse_listeners <<< "$snapshot" || ! group_listeners; then
        reset_listeners
        READ_ONLY=1
        return 1
    fi

    return 0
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

# I added this for testing purposes only
print_processes() {
    local i

    for i in "${!PROCESS_PIDS[@]}"; do
        printf '[%d] PID=%s COMMAND=%q UID=%q PORTS=%s\n' \
            "$i" \
            "${PROCESS_PIDS[i]}" \
            "${PROCESS_COMMANDS[i]}" \
            "${PROCESS_OWNERS[i]}" \
            "${PROCESS_PORTS[i]}"
    done
}