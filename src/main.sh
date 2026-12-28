#!/bin/bash
EGG_VERSION=1.0.0

LUA=garrysmod/lua
EGG=.egg
HOOK=$LUA/includes/modules/hook.lua
CFG=garrysmod/cfg
TURBO_REPO=Augaton/glua-turbo
RUSTY_REPO=Augaton/rusty-srcds

latest_turbo() {
    local url
    url=$(curl -s -m 10 -o /dev/null -w '%{redirect_url}' "https://github.com/$TURBO_REPO/releases/latest")
    [[ "$url" =~ /releases/tag/([A-Za-z0-9._-]+)$ ]] && echo "${BASH_REMATCH[1]}"
}

update_turbo() {
    local tag tmp=$EGG/glua-turbo.new file
    tag=$(latest_turbo)
    if [ -z "$tag" ]; then
        echo "glua-turbo: no release found, keeping the installed version"
        return
    fi
    if [ "$(cat "$EGG/glua-turbo/.release" 2>/dev/null)" = "$tag" ]; then
        echo "glua-turbo $tag is up to date"
        return
    fi
    rm -rf "$tmp"
    mkdir -p "$tmp"
    if curl -fsSL -m 20 "https://codeload.github.com/$TURBO_REPO/tar.gz/refs/tags/$tag" 2>/dev/null | tar -xz -C "$tmp" --strip-components=1 2>/dev/null; then
        for file in 1_meta 2_random_patches 3_glua_ext 4_net derma_convar_fix hook_v2; do
            [ -s "$tmp/$file.lua" ] || break
        done
        if [ -s "$tmp/$file.lua" ]; then
            echo "$tag" > "$tmp/.release"
            rm -rf "$EGG/glua-turbo"
            mv "$tmp" "$EGG/glua-turbo"
            echo "glua-turbo $tag installed"
            return
        fi
    fi
    rm -rf "$tmp"
    echo "glua-turbo $tag could not be installed, keeping the previous version"
}

panel_cvar() {
    local value=${2//[$'\r\n"']/}
    [ -n "$value" ] && printf '%s "%s"\n' "$1" "$value"
}

write_panel_cfg() {
    {
        panel_cvar hostname "$SERVER_NAME"
        panel_cvar sv_password "$SERVER_PASSWORD"
        panel_cvar sv_loadingurl "$LOADING_URL"
        panel_cvar sv_downloadurl "$FASTDL_URL"
        panel_cvar rcon_password "$RCON_PASSWORD"
    } > "$CFG/panel.cfg"
    [ -s "$CFG/panel.cfg" ] || return
    grep -qsE '^[[:space:]]*exec[[:space:]]+"?panel(\.cfg)?"?' "$CFG/server.cfg" || printf '\nexec panel.cfg\n' >> "$CFG/server.cfg"
}

use_hook() {
    [ -f "$EGG/glua-turbo/hook_v2.lua" ] && [ -f "$HOOK" ] || return
    grep -q print-super-hooks "$HOOK" || cp "$HOOK" "$EGG/hook.lua.original"
    cp "$EGG/glua-turbo/hook_v2.lua" "$HOOK"
}

restore_hook() {
    grep -qs print-super-hooks "$HOOK" || return
    [ -f "$EGG/hook.lua.original" ] && cp "$EGG/hook.lua.original" "$HOOK"
}

turbo_enabled() {
    case "$GLUA_TURBO" in
        1) return 0 ;;
        0) return 1 ;;
        *) [ "$SERVER_ENGINE" = original ] ;;
    esac
}

remove_turbo() {
    local file
    while read -r file; do
        [[ "$file" =~ ^[0-9]_[A-Za-z0-9_]+\.lua$ ]] && rm -f "$LUA/autorun/$file"
    done < <(printf '%s\n' {1_meta,2_random_patches,3_glua_ext,4_net}.lua; cat "$EGG/turbo-files" 2>/dev/null)
    rm -f "$EGG/turbo-files" "$LUA/autorun/client/derma_convar_fix.lua"
}

install_turbo() {
    local file
    mkdir -p "$LUA/autorun/client"
    for file in "$EGG"/glua-turbo/[0-9]_*.lua; do
        cp "$file" "$LUA/autorun/" && basename "$file" >> "$EGG/turbo-files"
    done
    cp "$EGG/glua-turbo/derma_convar_fix.lua" "$LUA/autorun/client/"
}

is_elf64() {
    [ "$(head -c 5 "$1" 2>/dev/null | od -An -tx1 | tr -d ' \n')" = 7f454c4602 ]
}

download_rusty() {
    local version=$1 zip=$EGG/rusty.zip bin=$EGG/lemni_srcds.new sha offset
    sha=$(curl -fsSL -m 15 "https://api.github.com/repos/$RUSTY_REPO/releases/tags/v$version" 2>/dev/null | tr ',' '\n' | awk '
        /"name": *"/ { found = index($0, "\"linux.zip\"") > 0 }
        found && match($0, /sha256:[0-9a-f]+/) { print substr($0, RSTART + 7, RLENGTH - 7); exit }')
    [[ "$sha" =~ ^[0-9a-f]{64}$ ]] || return 1
    curl -fsSL -m 120 -o "$zip" "https://github.com/$RUSTY_REPO/releases/download/v$version/linux.zip" 2>/dev/null || return 1
    echo "$sha  $zip" | sha256sum --check --status || return 1
    offset=$(LC_ALL=C grep -abo lemni_srcds "$zip" | head -n 1 | cut -d: -f1)
    [ "${offset:-0}" -ge 30 ] || return 1
    tail -c "+$((offset - 29))" "$zip" | gzip -dc > "$bin" 2>/dev/null
    is_elf64 "$bin" || return 1
    chmod +x "$bin"
    mv "$bin" lemni_srcds
}

pin_rusty() {
    if [[ ! "$RUSTY_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        rm -f "$EGG/rusty-pin"
        return
    fi
    export LEMNI_NO_UPDATE=1
    if [ "$(cat "$EGG/rusty-pin" 2>/dev/null)" = "$RUSTY_VERSION $(sha256sum 2>/dev/null < lemni_srcds)" ]; then
        echo "Rusty SRCDS is pinned to $RUSTY_VERSION"
        return
    fi
    if download_rusty "$RUSTY_VERSION"; then
        echo "$RUSTY_VERSION $(sha256sum < lemni_srcds)" > "$EGG/rusty-pin"
        echo "Rusty SRCDS $RUSTY_VERSION installed"
    else
        echo "WARNING: Rusty SRCDS $RUSTY_VERSION could not be installed, keeping the current version"
    fi
    rm -f "$EGG/rusty.zip" "$EGG/lemni_srcds.new"
}

check_modules() {
    local file name bad=()
    for file in "$LUA"/bin/gmsv_*.dll; do
        [ -f "$file" ] || continue
        name=${file##*/}
        case "$name" in
            *_linux64.dll) is_elf64 "$file" || bad+=("$name") ;;
            *) is_elf64 "${file%_*}_linux64.dll" || bad+=("$name") ;;
        esac
    done
    [ ${#bad[@]} -gt 0 ] || return
    echo "WARNING: these modules in $LUA/bin do not work here, install their _linux64.dll version:"
    printf '  - %s\n' "${bad[@]}"
}

write_panel_cfg

if turbo_enabled; then
    update_turbo
    remove_turbo
    install_turbo
else
    remove_turbo
fi

if turbo_enabled && [ "$SERVER_ENGINE" = original ]; then
    use_hook
else
    restore_hook
fi

if [ "$SERVER_ENGINE" = original ]; then
    mkdir -p "$LUA/bin" "$LUA/autorun/server"
    cp "$EGG/async_stdout/gmsv_async_stdout_linux64.dll" "$LUA/bin/"
    cp "$EGG/async_stdout/async_stdout.lua" "$LUA/autorun/server/"
    BIN=./bin/linux64/srcds
else
    rm -f "$LUA/bin/gmsv_async_stdout_linux64.dll" "$LUA/autorun/server/async_stdout.lua"
    BIN=./lemni_srcds
    pin_rusty
fi

MYSQL_SRC=$EGG/mysqloo/gmsv_mysqloo_linux64.dll
MYSQL_DST=$LUA/bin/gmsv_mysqloo_linux64.dll
if [ "$MYSQLOO" = 1 ]; then
    mkdir -p "$LUA/bin"
    cp "$MYSQL_SRC" "$MYSQL_DST"
elif cmp -s "$MYSQL_SRC" "$MYSQL_DST"; then
    rm -f "$MYSQL_DST"
fi

check_modules

if [ ! -f "$BIN" ]; then
    abort "$BIN not found: reinstall the server from the panel."
fi
chmod +x "$BIN"
echo "Egg $EGG_VERSION, engine: $SERVER_ENGINE, glua-turbo: $(turbo_enabled && echo on || echo off)"

ARGS=("$@")
[ "$LUA_REFRESH" = 1 ] || ARGS=(-disableluarefresh "${ARGS[@]}")
[ -n "$WORKSHOP_ID" ] && ARGS+=(+host_workshop_collection "$WORKSHOP_ID")
[ -n "$STEAM_ACC" ] && ARGS+=(+sv_setsteamaccount "$STEAM_ACC")
if [ -n "$EXTRA_ARGS" ]; then
    if EXTRA=$(xargs -n 1 printf '%s\n' <<< "$EXTRA_ARGS" 2>/dev/null); then
        mapfile -t EXTRA <<< "$EXTRA"
        ARGS+=("${EXTRA[@]}")
    else
        echo "WARNING: extra arguments ignored, a quote is not closed"
    fi
fi

export LD_LIBRARY_PATH="$PWD/bin/linux64:$PWD/linux64:$PWD/bin:$PWD${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
launch "$BIN" "${ARGS[@]}"
