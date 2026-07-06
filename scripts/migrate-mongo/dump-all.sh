#!/usr/bin/env bash
# mongodump de les 24 DBs (12 tenants × max + osiris).
# RF-1 — specs/migrate_mongo/spec.md
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

DRY_RUN=0
ONLY_INSTANCE=""
USE_ARCHIVE=0

usage() {
  cat <<'EOF'
Usage: dump-all.sh [options]

  --dry-run              Llista DBs i comandes sense executar dump
  --instance NAME        Només tenant (p.ex. abacus)
  --archive              Un sol fitxer --archive (format infra PRE/PRO)
  --backup-root PATH     Carpeta backup o path base per --archive

Variables: MONGO_HOST, MONGO_PORT, MONGO_USER, MONGO_PASS, MONGO_AUTHDB,
           BUILDOUT_DIR, MONGODUMP_BIN

Format infra estàndard:
  mongodbmax-pre-YYYYMMDD   (PRE, mongodump --archive)
  mongodbmax-pro-YYYYMMDD   (PRO cutover final)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --instance) ONLY_INSTANCE="$2"; shift 2 ;;
    --backup-root) BACKUP_ROOT="$2"; shift 2 ;;
    --archive) USE_ARCHIVE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "opció desconeguda: $1" ;;
  esac
done

BACKUP_ROOT="${BACKUP_ROOT:-${ROOT}/var/backups/max-migration/$(date +%Y%m%d)}"
MONGO_HOST="${MONGO_HOST:-mongodbmaxpre.upc.edu}"

instances=("${MAX_MIGRATE_INSTANCES[@]}")
if [ -n "$ONLY_INSTANCE" ]; then
  instances=("$ONLY_INSTANCE")
fi

if [ "$USE_ARCHIVE" -eq 1 ]; then
  if [[ "$MONGO_HOST" == *pre* ]]; then
    archive_label="pre"
  else
    archive_label="pro"
  fi
  ARCHIVE_FILE="${ARCHIVE_FILE:-${BACKUP_ROOT%/}/mongodbmax-${archive_label}-$(date +%Y%m%d)}"
  db_args=()
  for instance in "${instances[@]}"; do
    while IFS= read -r db; do
      db_args+=(--db "$db")
    done < <(max_migrate_dbs_for_instance "$instance")
  done
  if [ ${#instances[@]} -eq ${#MAX_MIGRATE_INSTANCES[@]} ] && [ -z "$ONLY_INSTANCE" ]; then
    db_args=()  # dump complet del host
  fi
  dump="${MONGODUMP_BIN:-mongodump}"
  if [ "$DRY_RUN" -eq 0 ]; then
    dump="$(mongodump_bin)"
    mkdir -p "$(dirname "$ARCHIVE_FILE")"
  fi
  log "Host: ${MONGO_HOST} archive: ${ARCHIVE_FILE}"
  if [ "$DRY_RUN" -eq 1 ]; then
    log "[dry-run] mongodump $(mongo_host_arg) $(mongo_auth_args) --archive=${ARCHIVE_FILE} ${db_args[*]:-<all dbs>}"
  else
    # shellcheck disable=SC2086
    "$dump" $(mongo_host_arg) $(mongo_auth_args) --archive="$ARCHIVE_FILE" "${db_args[@]}"
    log "Archive escrit: $ARCHIVE_FILE ($(du -h "$ARCHIVE_FILE" | cut -f1))"
  fi
  exit 0
fi

dump_one() {
  local db="$1"
  local out="${BACKUP_ROOT}/${db}"
  local dump="${MONGODUMP_BIN:-mongodump}"
  if [ "$DRY_RUN" -eq 0 ]; then
    dump="$(mongodump_bin)"
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    log "[dry-run] mongodump $(mongo_host_arg) $(mongo_auth_args) --db $db -v --out $out"
  else
    log "Dump $db → $out"
    # shellcheck disable=SC2086
    "$dump" $(mongo_host_arg) $(mongo_auth_args) --db "$db" -v --out "$out"
  fi
}

log "Host: ${MONGO_HOST}:${MONGO_PORT:-27017} backup: ${BACKUP_ROOT}"
count=0
for instance in "${instances[@]}"; do
  while IFS= read -r db; do
    dump_one "$db"
    count=$((count + 1))
  done < <(max_migrate_dbs_for_instance "$instance")
done

log "Total DBs: $count"
if [ "$DRY_RUN" -eq 1 ]; then
  log "Dry-run complet — cap fitxer escrit"
fi
