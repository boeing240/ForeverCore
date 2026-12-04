#!/usr/bin/env bash
# Свой локальный CA + сертификат для trinity.actual.battle.net в docker/certs.
# Клиент (Windows) должен доверять CA: см. docker/trust-windows.ps1.
#   bash docker/scripts/make-certs.sh
set -euo pipefail
OUT="${OUT:-$(cd "$(dirname "$0")/../.." && pwd)/docker/certs}"
mkdir -p "$OUT" && cd "$OUT"

if [ -f chain.pem ] && [ -f server.key ]; then
    echo "Сертификаты уже есть в $OUT (удалите их, чтобы перевыпустить)."
    exit 0
fi

cat > ca.cnf <<'EOF'
[req]
distinguished_name=dn
x509_extensions=ca
prompt=no
[dn]
CN=WoW Forever Local CA
[ca]
basicConstraints=critical,CA:TRUE
keyUsage=critical,keyCertSign,cRLSign
subjectKeyIdentifier=hash
nameConstraints=critical,permitted;DNS:actual.battle.net
EOF

cat > server.cnf <<'EOF'
[req]
distinguished_name=dn
prompt=no
[dn]
CN=trinity.actual.battle.net
EOF

cat > leaf.ext <<'EOF'
subjectAltName=DNS:trinity.actual.battle.net
extendedKeyUsage=serverAuth
authorityKeyIdentifier=keyid:always
EOF

openssl req -x509 -newkey rsa:3072 -nodes -keyout ca.key -out ca.pem -days 825 -config ca.cnf
openssl req -new -newkey rsa:2048 -nodes -keyout server.key -out server.csr -config server.cnf
openssl x509 -req -in server.csr -CA ca.pem -CAkey ca.key -CAcreateserial -out server.pem -days 825 -extfile leaf.ext
cat server.pem ca.pem > chain.pem

rm -f server.csr
chmod 600 ca.key server.key
echo "Готово: $OUT/chain.pem + $OUT/server.key (CA: $OUT/ca.pem)"
echo "Теперь один раз с правами администратора: powershell -File docker/trust-windows.ps1"
