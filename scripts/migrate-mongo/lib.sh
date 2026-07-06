# shellcheck shell=bash
# Helpers compartits — scripts/migrate-mongo/
set -euo pipefail

MIGRATE_MONGO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=instances.sh
source "${MIGRATE_MONGO_DIR}/instances.sh"

log() { printf '[migrate-mongo] %s\n' "$*"; }
die() { printf '[migrate-mongo] ERROR: %s\n' "$*" >&2; exit 1; }

# Ignora args buits (copy-paste amb "\  --flag" a la mateixa línia)
is_blank_arg() {
  [[ -z "${1//[[:space:]]/}" ]]
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "cal '$1' al PATH (MongoDB Database Tools o buildout bin/)"
}

# Prefer buildout bin, then system tools
mongodump_bin() {
  if [ -n "${MONGODUMP_BIN:-}" ]; then
    echo "$MONGODUMP_BIN"
  elif [ -x "${BUILDOUT_DIR:-}/bin/mongodump" ]; then
    echo "${BUILDOUT_DIR}/bin/mongodump"
  elif command -v mongodump >/dev/null 2>&1; then
    command -v mongodump
  else
    die "mongodump no trobat — exporta MONGODUMP_BIN o BUILDOUT_DIR"
  fi
}

mongorestore_bin() {
  if [ -n "${MONGORESTORE_BIN:-}" ]; then
    echo "$MONGORESTORE_BIN"
  elif [ -x "${BUILDOUT_DIR:-}/bin/mongorestore" ]; then
    echo "${BUILDOUT_DIR}/bin/mongorestore"
  elif command -v mongorestore >/dev/null 2>&1; then
    command -v mongorestore
  else
    die "mongorestore no trobat — exporta MONGORESTORE_BIN o BUILDOUT_DIR"
  fi
}

mongosh_bin() {
  if [ -n "${MONGOSH_BIN:-}" ]; then
    echo "$MONGOSH_BIN"
    return
  fi
  if command -v mongosh >/dev/null 2>&1; then
    command -v mongosh
    return
  fi
  # U0 local: mongosh dins contenidor max-platform
  local container="${MONGO_CONTAINER:-}"
  if [ -z "$container" ] && command -v docker >/dev/null 2>&1; then
    container="$(docker ps --format '{{.Names}}' | grep -E 'mongo-1$' | head -1 || true)"
  fi
  if [ -n "$container" ]; then
    echo "docker-exec:${container}"
    return
  fi
  die "mongosh no trobat — instal·la MongoDB Shell o exporta MONGO_CONTAINER"
}

mongosh_eval() {
  local js="$1"
  local msh
  msh="$(mongosh_bin)"
  if [[ "$msh" == docker-exec:* ]]; then
    local container="${msh#docker-exec:}"
    docker exec "$container" mongosh --quiet --eval "$js"
    return
  fi
  if [ -n "${MONGO_USER:-}" ]; then
    "$msh" --quiet \
      --host "$HOST" --port "$PORT" \
      -u "$MONGO_USER" -p "$MONGO_PASS" --authenticationDatabase "${MONGO_AUTHDB:-admin}" \
      --eval "$js"
  else
    "$msh" --quiet --host "$HOST" --port "$PORT" --eval "$js"
  fi
}

mongo_auth_args() {
  local user="${MONGO_USER:-}"
  local pass="${MONGO_PASS:-}"
  local authdb="${MONGO_AUTHDB:-admin}"
  if [ -n "$user" ]; then
    printf -- '--username %s --password %s --authenticationDatabase %s' \
      "$user" "$pass" "$authdb"
  fi
}

mongo_host_arg() {
  local host="${1:-${MONGO_HOST:-localhost}}"
  local port="${MONGO_PORT:-27017}"
  if [[ "$host" == *:* ]]; then
    printf -- '--host %s' "$host"
  else
    printf -- '--host %s --port %s' "$host" "$port"
  fi
}
