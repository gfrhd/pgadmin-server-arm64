#!/bin/bash
# Starts pgAdmin from an unpacked package root and requests the login page.
# usage: smoke-test.sh PACKAGE_ROOT
set -euo pipefail
app=$(realpath "$1")/usr/pgadmin4
t=$(mktemp -d); pid=
trap '[ -z "$pid" ] || kill "$pid" 2>/dev/null || true; rm -rf "$t"' EXIT
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$t"
py="$app/venv/bin/python3"
port=${TEST_PORT:-5051}
cat > "$t/config_local.py" <<C
SERVER_MODE = True
DATA_DIR = '$t/data'
LOG_FILE = '$t/pgadmin.log'
SQLITE_PATH = '$t/data/pgadmin4.db'
SESSION_DB_PATH = '$t/data/sessions'
STORAGE_DIR = '$t/data/storage'
AZURE_CREDENTIAL_CACHE_DIR = '$t/data/azure'
KERBEROS_CCACHE_DIR = '$t/data/krb'
DEFAULT_SERVER = '127.0.0.1'
DEFAULT_SERVER_PORT = $port
UPGRADE_CHECK_ENABLED = False
C
"$py" -c 'import psycopg, gssapi, cryptography, bcrypt, PIL.Image, psutil, nacl.bindings, sqlalchemy, google.protobuf, pydantic_core
assert psycopg.pq.__impl__ == "c", psycopg.pq.__impl__
print("modules ok, libpq", psycopg.pq.version())'
export PGADMIN_SETUP_EMAIL=test@example.com PGADMIN_SETUP_PASSWORD=$RANDOM$RANDOM$RANDOM
cd "$app/web"
"$py" setup.py setup-db
"$py" pgAdmin4.py > "$t/out" 2>&1 & pid=$!
for _ in $(seq 60); do
  if curl -fsS -m 5 "http://127.0.0.1:$port/login" -o "$t/login" 2>/dev/null; then
    grep -qi pgadmin "$t/login" && { echo "login page ok"; exit 0; }
  fi
  kill -0 "$pid" 2>/dev/null || break
  sleep 1
done
cat "$t/out"; echo "pgAdmin did not come up" >&2; exit 1
