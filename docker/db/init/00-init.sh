#!/bin/bash
# Первый старт контейнера db: базы и пользователь trinity с паролем из .env (DB_PASSWORD).
# Остальные .sql в этом каталоге (auth, characters, playerbot, world, hotfixes) выполняются после,
# в алфавитном порядке, и уже от имени root.
set -euo pipefail

if [ -z "${DB_PASSWORD:-}" ]; then
    echo "ERROR: DB_PASSWORD не задан (см. .env)" >&2
    exit 1
fi

mysql --protocol=socket -uroot -p"${MYSQL_ROOT_PASSWORD}" <<SQL
CREATE DATABASE IF NOT EXISTS \`world\`      DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE DATABASE IF NOT EXISTS \`hotfixes\`   DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE DATABASE IF NOT EXISTS \`auth\`       DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE DATABASE IF NOT EXISTS \`characters\` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE DATABASE IF NOT EXISTS \`playerbot\`  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;

CREATE USER IF NOT EXISTS 'trinity'@'%' IDENTIFIED BY '${DB_PASSWORD}';
ALTER USER 'trinity'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`world\`.*      TO 'trinity'@'%';
GRANT ALL PRIVILEGES ON \`hotfixes\`.*   TO 'trinity'@'%';
GRANT ALL PRIVILEGES ON \`auth\`.*       TO 'trinity'@'%';
GRANT ALL PRIVILEGES ON \`characters\`.* TO 'trinity'@'%';
GRANT ALL PRIVILEGES ON \`playerbot\`.*  TO 'trinity'@'%';
FLUSH PRIVILEGES;
SQL

echo "[db-init] базы и пользователь trinity готовы"
