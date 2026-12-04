#!/usr/bin/env bash
# First-run configuration for the ForeverCore containers.
# The image ships the stock .conf.dist files; this script copies them into the mounted
# /etc/forever on the first start and points them at the docker network (db), /data, /logs
# and /certs. Everything it writes lands on the host mount, so edits survive restarts.
set -euo pipefail

CONF_DIR=${CONF_DIR:-/etc/forever}
ETC_DIR=${ETC_DIR:-/opt/forever/etc}
DB_HOST=${DB_HOST:-db}
DB_PORT=${DB_PORT:-3306}
DB_USER=${DB_USER:-trinity}
DB_PASSWORD=${DB_PASSWORD:-trinity}
# The Forever client build this server accepts on top of the realm's own build.
# 71139 has no known auth key, hence Network.SkipBuildAuthKeyCheck = 1 below.
ACCEPT_BUILDS=${ACCEPT_BUILDS:-71139}

mkdir -p "$CONF_DIR" /logs /data

esc() { printf '%s' "$1" | sed -e 's/[\/&|]/\\&/g'; }
PW=$(esc "$DB_PASSWORD")

if [ ! -f "$CONF_DIR/worldserver.conf" ]; then
    echo "[entrypoint] writing $CONF_DIR/worldserver.conf from worldserver.conf.dist"
    cp "$ETC_DIR/worldserver.conf.dist" "$CONF_DIR/worldserver.conf"
    sed -i \
        -e 's|^DataDir *=.*|DataDir = "/data"|' \
        -e 's|^SourceDirectory *=.*|SourceDirectory = "/src"|' \
        -e 's|^LogsDir *=.*|LogsDir = "/logs"|' \
        -e 's|^RealmID *=.*|RealmID = 70|' \
        -e 's|^BindIP *=.*|BindIP = "0.0.0.0"|' \
        -e 's|^Network.SkipBuildAuthKeyCheck *=.*|Network.SkipBuildAuthKeyCheck = 1|' \
        -e "s|^LoginDatabaseInfo *=.*|LoginDatabaseInfo = \"$DB_HOST;$DB_PORT;$DB_USER;$PW;auth\"|" \
        -e "s|^WorldDatabaseInfo *=.*|WorldDatabaseInfo = \"$DB_HOST;$DB_PORT;$DB_USER;$PW;world\"|" \
        -e "s|^CharacterDatabaseInfo *=.*|CharacterDatabaseInfo = \"$DB_HOST;$DB_PORT;$DB_USER;$PW;characters\"|" \
        -e "s|^HotfixDatabaseInfo *=.*|HotfixDatabaseInfo = \"$DB_HOST;$DB_PORT;$DB_USER;$PW;hotfixes\"|" \
        "$CONF_DIR/worldserver.conf"
    printf '\nRealm.AlsoAcceptBuilds = "%s"\nNetwork.EnterEncryptedModeRegionGroup = 8\nExpansion = 0\n' "$ACCEPT_BUILDS" >> "$CONF_DIR/worldserver.conf"
fi

if [ ! -f "$CONF_DIR/bnetserver.conf" ]; then
    echo "[entrypoint] writing $CONF_DIR/bnetserver.conf from bnetserver.conf.dist"
    cp "$ETC_DIR/bnetserver.conf.dist" "$CONF_DIR/bnetserver.conf"
    sed -i \
        -e 's|^BindIP *=.*|BindIP = "0.0.0.0"|' \
        -e 's|^CertificatesFile *=.*|CertificatesFile = "/certs/chain.pem"|' \
        -e 's|^PrivateKeyFile *=.*|PrivateKeyFile = "/certs/server.key"|' \
        -e 's|^LoginREST.ExternalAddress *=.*|LoginREST.ExternalAddress = "trinity.actual.battle.net"|' \
        -e 's|^LoginREST.LocalAddress *=.*|LoginREST.LocalAddress = "trinity.actual.battle.net"|' \
        -e "s|^LoginDatabaseInfo *=.*|LoginDatabaseInfo = \"$DB_HOST;$DB_PORT;$DB_USER;$PW;auth\"|" \
        "$CONF_DIR/bnetserver.conf"
    # the Forever client only accepts this content set id
    grep -q '^Realm.CfgContentSetID' "$CONF_DIR/bnetserver.conf" \
        && sed -i 's|^Realm.CfgContentSetID *=.*|Realm.CfgContentSetID = 137|' "$CONF_DIR/bnetserver.conf" \
        || printf '\nRealm.CfgContentSetID = 137\n' >> "$CONF_DIR/bnetserver.conf"
    printf '\nRealm.AlsoAcceptBuilds = "%s"\n' "$ACCEPT_BUILDS" >> "$CONF_DIR/bnetserver.conf"
fi

exec "$@"
