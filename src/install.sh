#!/bin/bash
set -eo pipefail
SERVER=/mnt/server
EGG=$SERVER/.egg
BACKUP=$EGG/backup
TMP=$(mktemp -d)
TURBO_COMMIT=f30aa83de8369867e5d83edbaeabcb5957f1e8f3
MYSQLOO_VERSION=9.7.6
MYSQLOO_SHA256=13b07a4bce3a29d3d1e5484ea8da34dfbc8ea329294947a0081fa7981431d36e
USER_FILES=(cfg/{server,autoexec,mount,network,game,listenserver}.cfg cfg/mapcycle.txt settings/users.txt)

fail() {
    echo "ERROR: $1"
    exit 1
}

save_user_files() {
    local file
    [ -d "$BACKUP" ] && return
    mkdir -p "$BACKUP.new"
    for file in "${USER_FILES[@]}"; do
        [ -f "$SERVER/garrysmod/$file" ] || continue
        mkdir -p "$BACKUP.new/$(dirname "$file")"
        cp -p "$SERVER/garrysmod/$file" "$BACKUP.new/$file"
    done
    mv "$BACKUP.new" "$BACKUP"
}

restore_user_files() {
    [ -d "$BACKUP" ] || return 0
    mkdir -p "$SERVER/garrysmod"
    cp -rp "$BACKUP/." "$SERVER/garrysmod/" && rm -rf "$BACKUP"
}

finish() {
    restore_user_files
    rm -rf "$TMP"
}

download() {
    curl -fsSL --retry 3 --connect-timeout 15 -o "$2" "$1" || fail "download failed: $1"
}

fetch_release() {
    local repo=$1 file=$2 out=$3 sha
    sha=$(curl -fsSL --retry 3 --connect-timeout 15 "https://api.github.com/repos/$repo/releases/latest" |
        jq -r --arg f "$file" '.assets[] | select(.name == $f) | .digest // empty') || true
    [[ "$sha" =~ ^sha256:[0-9a-f]{64}$ ]] || fail "SHA-256 not found for $repo/$file, try again in an hour"
    download "https://github.com/$repo/releases/latest/download/$file" "$TMP/$file"
    echo "${sha#sha256:}  $TMP/$file" | sha256sum --check --status || fail "$file is corrupted"
    [ "$TMP/$file" = "$out" ] || mv "$TMP/$file" "$out"
    echo "$file verified"
}

[ "$(uname -m)" = x86_64 ] || fail "this server needs an x86-64 CPU"

mkdir -p "$SERVER/steamcmd" "$SERVER/steamapps" "$EGG"/{async_stdout,mysqloo}
rm -rf "$BACKUP.new"
trap finish EXIT
save_user_files

echo "Installing SteamCMD"
download https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz "$TMP/steamcmd.tar.gz"
tar -xzf "$TMP/steamcmd.tar.gz" -C "$SERVER/steamcmd"
chown -R root:root "$SERVER"
export HOME=$SERVER

echo "Installing Garry's Mod"
cd "$SERVER/steamcmd"
for try in 1 2 3; do
    ./steamcmd.sh +force_install_dir "$SERVER" +login anonymous +app_update "$SRCDS_APPID" -beta "$SRCDS_BETAID" validate +quit && break
    [ "$try" = 3 ] && fail "SteamCMD could not install Garry's Mod, check the disk space (10 GB recommended)"
    echo "SteamCMD failed, trying again"
    sleep 5
done

mkdir -p "$SERVER"/.steam/sdk{32,64}
cp linux32/steamclient.so "$SERVER/.steam/sdk32/"
cp linux64/steamclient.so "$SERVER/.steam/sdk64/"

echo "Installing optimizations"
cd "$SERVER"
fetch_release Augaton/rusty-srcds linux.zip "$TMP/linux.zip"
unzip -oq "$TMP/linux.zip" lemni_srcds LEMNI_LICENSE.txt LEMNI_THIRD_PARTY_LICENSES.txt -d "$SERVER"
fetch_release Augaton/gmsv_async_stdout gmsv_async_stdout_linux64.dll "$EGG/async_stdout/gmsv_async_stdout_linux64.dll"
fetch_release Augaton/gmsv_async_stdout async_stdout.lua "$EGG/async_stdout/async_stdout.lua"

download "https://github.com/FredyH/MySQLOO/releases/download/$MYSQLOO_VERSION/gmsv_mysqloo_linux64.dll" "$TMP/mysqloo.dll"
echo "$MYSQLOO_SHA256  $TMP/mysqloo.dll" | sha256sum --check --status || fail "MySQLOO is corrupted"
mv "$TMP/mysqloo.dll" "$EGG/mysqloo/gmsv_mysqloo_linux64.dll"

download "https://codeload.github.com/Augaton/glua-turbo/tar.gz/$TURBO_COMMIT" "$TMP/turbo.tar.gz"
rm -rf "$EGG/glua-turbo"
mkdir -p "$EGG/glua-turbo"
tar -xzf "$TMP/turbo.tar.gz" -C "$EGG/glua-turbo" --strip-components=1

restore_user_files
if ! grep -qs '[^[:space:]]' garrysmod/cfg/server.cfg; then
    cat > garrysmod/cfg/server.cfg <<'CFG'
hostname "Garry's Mod"
sv_password ""
sv_loadingurl ""
sv_downloadurl ""
sv_region 255
sv_lan 0

sv_minrate 75000
sv_maxrate 0
net_splitpacket_maxrate 45000
gmod_physiterations 2
decalfrequency 12

sbox_maxprops 100
sbox_maxragdolls 5
sbox_maxnpcs 10
sbox_maxballoons 10
sbox_maxeffects 10
sbox_maxdynamite 10
sbox_maxlamps 10
sbox_maxthrusters 10
sbox_maxwheels 10
sbox_maxhoverballs 10
sbox_maxvehicles 20
sbox_maxbuttons 10
sbox_maxsents 20
sbox_maxemitters 5
sbox_godmode 0
sbox_noclip 0

exec banned_ip.cfg
exec banned_user.cfg
exec panel.cfg
CFG
fi
touch garrysmod/cfg/banned_{ip,user}.cfg

rm -rf "$EGG/start"
mkdir -p "$EGG/start"
cat > start.sh <<'START'
@START@
START
cat > "$EGG/start/main.sh" <<'MAIN'
@MAIN@
MAIN
chmod +x start.sh lemni_srcds
echo "Installation complete"
