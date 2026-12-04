#!/usr/bin/env bash
# Готовит docker/db/init: схемы auth/characters/playerbot из апстрима + world/hotfixes
# из официального релиза базы ForeverCore (TDB_full_forever_*.7z).
#
#   Linux/macOS:  bash docker/scripts/fetch-db.sh
#   Windows:      powershell -File docker/scripts/fetch-db.ps1      (то же самое в контейнере)
#
# Нужны: curl, 7z (p7zip), tar. Скрипт идемпотентен — можно запускать повторно.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
OUT="${OUT:-$ROOT/docker/db/init}"
UPSTREAM_REPO="${UPSTREAM_REPO:-Karrz1/ForeverCore}"
UPSTREAM_REF="${UPSTREAM_REF:-forever-bots}"
API="https://api.github.com/repos/$UPSTREAM_REPO"
RAW="https://raw.githubusercontent.com/$UPSTREAM_REPO/$UPSTREAM_REF/sql"

mkdir -p "$OUT"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

say() { printf '\033[36m==> %s\033[0m\n' "$*"; }

say "Ищу последний релиз базы (forever-tdb-*)"
tag=$(curl -fsSL "$API/releases?per_page=30" \
      | tr ',' '\n' | grep -o '"tag_name":"forever-tdb-[^"]*"' | head -1 | sed 's/.*"\(forever-tdb-[^"]*\)"/\1/')
[ -n "${tag:-}" ] || { echo "не нашёл релиз forever-tdb-*" >&2; exit 1; }
echo "    релиз: $tag"

url=$(curl -fsSL "$API/releases/tags/$tag" \
      | tr ',' '\n' | grep -o '"browser_download_url":"[^"]*TDB_full_forever[^"]*\.7z"' \
      | head -1 | sed 's/.*"\(https[^"]*\)"/\1/')
[ -n "${url:-}" ] || { echo "не нашёл TDB_full_forever*.7z в $tag" >&2; exit 1; }

say "Скачиваю $(basename "$url")"
curl -fL --retry 3 -o "$TMP/tdb.7z" "$url"
7z x -y -o"$TMP/x" "$TMP/tdb.7z" >/dev/null

world=$(ls "$TMP"/x/TDB_full_world_*.sql 2>/dev/null | head -1)
hotfix=$(ls "$TMP"/x/TDB_full_hotfixes_*.sql 2>/dev/null | head -1)
[ -n "$world" ] && [ -n "$hotfix" ] || { echo "в архиве нет TDB_full_world/hotfixes .sql" >&2; exit 1; }

say "world.sql / hotfixes.sql"
{ echo 'USE `world`;';    cat "$world";  } > "$OUT/20-world.sql"
{ echo 'USE `hotfixes`;'; cat "$hotfix"; } > "$OUT/30-hotfixes.sql"

say "Схемы auth и characters из $UPSTREAM_REPO@$UPSTREAM_REF"
curl -fsSL "$RAW/base/auth_database.sql"       | { echo 'USE `auth`;';       cat; } > "$OUT/05-auth.sql"
curl -fsSL "$RAW/base/characters_database.sql" | { echo 'USE `characters`;'; cat; } > "$OUT/06-characters.sql"

say "Общая база ботов (playerbot_shared)"
curl -fsSL "$RAW/playerbot_shared/playerbot_shared_schema.sql" | { echo 'USE `playerbot`;'; cat; } > "$OUT/10-playerbot-schema.sql"
curl -fsSL "$RAW/playerbot_shared/playerbot_shared_data.sql"   | { echo 'USE `playerbot`;'; cat; } > "$OUT/11-playerbot-data.sql"

say "Готово:"
ls -lh "$OUT"
echo
echo "Дальше:  docker compose up -d   (первый старт импортирует базы, 20-40 минут)"
