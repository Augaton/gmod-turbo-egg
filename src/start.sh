#!/bin/bash
cd "$(dirname "$(readlink -f "$0")")" || exit 1

EGG_REPO=Augaton/gmod-turbo-egg
RUN=.egg/start
LAUNCH_ARGS=("$@")

script_version() {
    sed -n 's/^EGG_VERSION=\([0-9]\+\.[0-9]\+\.[0-9]\+\)$/\1/p' "$1" 2>/dev/null | head -n 1
}

latest_script() {
    local url
    url=$(curl -s -m 10 -o /dev/null -w '%{redirect_url}' "https://github.com/$EGG_REPO/releases/latest")
    [[ "$url" =~ /releases/tag/v([0-9]+\.[0-9]+\.[0-9]+)$ ]] && echo "${BASH_REMATCH[1]}"
}

is_newer() {
    [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | tail -n 1)" = "$1" ]
}

check_script() {
    (cd "$1" && sha256sum --check --status main.sh.sha256) &&
        [ "$(script_version "$1/main.sh")" = "$2" ] &&
        bash -n "$1/main.sh" 2>/dev/null
}

update_script() {
    local current latest file new=$RUN/new
    current=$(script_version "$RUN/main.sh")
    latest=$(latest_script)
    [ -n "$latest" ] && is_newer "$latest" "${current:-0.0.0}" || return
    [ "$(cat "$RUN/rejected" 2>/dev/null)" = "$latest" ] && return
    rm -rf "$new"
    mkdir -p "$new"
    for file in main.sh main.sh.sha256; do
        curl -fsSL -m 20 -o "$new/$file" "https://raw.githubusercontent.com/$EGG_REPO/v$latest/src/$file" 2>/dev/null
    done
    if check_script "$new" "$latest" 2>/dev/null; then
        [ -s "$RUN/main.sh" ] && cp "$RUN/main.sh" "$RUN/previous.sh"
        : > "$RUN/trial"
        mv "$new/main.sh" "$RUN/main.sh"
        echo "Start script updated to $latest"
    else
        echo "WARNING: start script $latest could not be verified, keeping ${current:-the current one}"
    fi
    rm -rf "$new"
}

rollback() {
    script_version "$RUN/main.sh" > "$RUN/rejected"
    rm -f "$RUN/trial"
    [ -s "$RUN/previous.sh" ] || return 1
    mv "$RUN/previous.sh" "$RUN/main.sh"
    echo "WARNING: start script $(cat "$RUN/rejected") failed, back to $(script_version "$RUN/main.sh")"
}

on_exit() {
    local code=$?
    trap - EXIT TERM INT
    [ -f "$RUN/trial" ] && rollback && exec bash ./start.sh "${LAUNCH_ARGS[@]}"
    exit "$code"
}

abort() {
    trap - EXIT
    rm -f "$RUN/trial"
    echo "$1"
    exit 1
}

launch() {
    trap - EXIT TERM INT
    rm -f "$RUN/trial"
    exec "$@"
}

mkdir -p "$RUN"
[ -f "$RUN/trial" ] && [ "$(wc -l < "$RUN/trial")" -ge 2 ] && rollback
[ "$SCRIPT_UPDATE" = 0 ] || update_script
[ -s "$RUN/main.sh" ] || abort "$RUN/main.sh not found: reinstall the server from the panel."

trap on_exit EXIT
trap 'trap - EXIT; exit 143' TERM INT
[ -f "$RUN/trial" ] && echo try >> "$RUN/trial"
source "$RUN/main.sh"
