#!/usr/bin/env bash
# U0 local — upgrade-check contra mongo de max-platform (port 27018 per defecte).
set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
HOST="${MONGO_HOST:-127.0.0.1}"
PORT="${MONGO_HOST_PORT:-27018}"

log() { printf '[local-u0] %s\n' "$*"; }

if ! command -v docker >/dev/null 2>&1; then
  log "Docker no disponible — ometent U0"
  exit 0
fi

if ! docker ps --format '{{.Names}}' | grep -qE 'max-platform.*mongo|mongo'; then
  log "Arrenca max-platform: cd max-platform && docker compose up -d mongo"
  log "Comprovant només si el port $PORT respon..."
fi

export MONGO_PORT="$PORT"
if "${SCRIPT_DIR}/upgrade-check.sh" "$HOST"; then
  log "U0 OK — Mongo ${HOST}:${PORT} compatible amb feature 3"
else
  exit 1
fi
