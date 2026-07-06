#!/usr/bin/env bash
# Arranca MongoDB per als tests d'integració MAX (tests.ini → mongodb://localhost/tests).
set -euo pipefail

CONTAINER_NAME="${MAX_TEST_MONGO_CONTAINER:-maxserver-test-mongo}"
MONGO_PORT="${MAX_TEST_MONGO_PORT:-27017}"
MONGO_IMAGE="${MAX_TEST_MONGO_IMAGE:-mongo:3.6}"

port_open() {
  if command -v nc >/dev/null 2>&1; then
    nc -z 127.0.0.1 "$MONGO_PORT" 2>/dev/null
    return
  fi
  python - <<PY
import socket
s = socket.socket()
s.settimeout(1)
try:
    s.connect(("127.0.0.1", $MONGO_PORT))
except Exception:
    raise SystemExit(1)
finally:
    s.close()
PY
}

if port_open; then
  echo "MongoDB ja escolta a 127.0.0.1:$MONGO_PORT"
  exit 0
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: cal MongoDB a localhost:$MONGO_PORT (tests.ini)." >&2
  echo "Instal·la Docker o arrenca mongod manualment abans de ./bin/coverage." >&2
  exit 1
fi

if docker ps -a --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  echo "Reiniciant contenidor $CONTAINER_NAME..."
  docker start "$CONTAINER_NAME" >/dev/null
else
  echo "Creant contenidor $CONTAINER_NAME ($MONGO_IMAGE) al port $MONGO_PORT..."
  docker run -d \
    --name "$CONTAINER_NAME" \
    -p "127.0.0.1:${MONGO_PORT}:27017" \
    "$MONGO_IMAGE" >/dev/null
fi

echo -n "Esperant MongoDB"
for _ in $(seq 1 30); do
  if docker exec "$CONTAINER_NAME" mongo --eval 'db.runCommand({ ping: 1 })' >/dev/null 2>&1 \
    || docker exec "$CONTAINER_NAME" mongosh --eval 'db.runCommand({ ping: 1 })' >/dev/null 2>&1; then
    echo " OK"
    echo "MongoDB llest per tests (db: tests, url: mongodb://localhost:$MONGO_PORT)"
    exit 0
  fi
  echo -n "."
  sleep 1
done

echo
echo "ERROR: MongoDB no ha respost a temps." >&2
exit 1
