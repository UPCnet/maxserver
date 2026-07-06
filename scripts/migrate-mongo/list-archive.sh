#!/usr/bin/env bash
# Llista DBs / namespaces dins un fitxer mongodump --archive (sense restaurar).
set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

ARCHIVE=""
USE_DOCKER=1

usage() {
  cat <<'EOF'
Usage: list-archive.sh --archive PATH

Mostra namespaces presents a l'arxiu (via mongorestore --dryRun).
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --archive) ARCHIVE="$2"; shift 2 ;;
    --no-docker) USE_DOCKER=0; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "opció desconeguda: $1" ;;
  esac
done

[ -n "$ARCHIVE" ] && [ -f "$ARCHIVE" ] || die "cal --archive PATH vàlid"

archive_abs="$(cd "$(dirname "$ARCHIVE")" && pwd)/$(basename "$ARCHIVE")"
archive_dir="$(dirname "$archive_abs")"
archive_file="$(basename "$archive_abs")"

if [ "$USE_DOCKER" -eq 1 ]; then
  MONGO_IMAGE="${MONGO_DOCKER_IMAGE:-mongo:8.0.9}"
  docker run --rm \
    -v "${archive_dir}:/backup:ro" \
    "$MONGO_IMAGE" \
    mongorestore --dryRun --archive="/backup/${archive_file}" 2>&1 \
    | grep -E 'archive prelude|finished restoring|reading metadata' \
    | sed 's/^/  /' || true
else
  mongorestore --dryRun --archive="$archive_abs" 2>&1 \
    | grep -E 'archive prelude|finished restoring|reading metadata' \
    | sed 's/^/  /' || true
fi

log "DBs esperades PRO (12 tenants):"
max_migrate_all_dbs | sed 's/^/  /'

log "DBs esperades PRE (6 tenants):"
for i in "${MAX_MIGRATE_PRE_INSTANCES[@]}"; do
  max_migrate_dbs_for_instance "$i" | sed 's/^/  /'
done
