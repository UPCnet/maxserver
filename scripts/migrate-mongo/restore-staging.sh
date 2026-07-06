#!/usr/bin/env bash
# mongorestore cap a cluster Mongo 8.x (PRE/PRO o local U0).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

DRY_RUN=0
ONLY_INSTANCE=""
SKIP_VERIFY=0
BACKUP_ROOT=""

usage() {
  cat <<'EOF'
Usage: restore-staging.sh --backup-root PATH [options]

  --backup-root PATH     Directori amb subcarpetes max_* / osiris_* (obligatori)
  --dry-run              Llista restores sense executar
  --instance NAME        Només un tenant pilot
  --skip-verify          No cridar verify-counts.py al final

Variables: STAGING_HOST (o MONGO_HOST), MONGO_USER, MONGO_PASS, MONGO_AUTHDB
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --instance) ONLY_INSTANCE="$2"; shift 2 ;;
    --backup-root) BACKUP_ROOT="$2"; shift 2 ;;
    --skip-verify) SKIP_VERIFY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "opció desconeguda: $1" ;;
  esac
done

[ -n "$BACKUP_ROOT" ] || die "cal --backup-root"
if [ "$DRY_RUN" -eq 0 ]; then
  [ -d "$BACKUP_ROOT" ] || die "no existeix BACKUP_ROOT: $BACKUP_ROOT"
fi

MONGO_HOST="${STAGING_HOST:-${MONGO_HOST:-localhost}}"
MONGO_PORT="${MONGO_PORT:-27017}"

instances=("${MAX_MIGRATE_INSTANCES[@]}")
if [ -n "$ONLY_INSTANCE" ]; then
  instances=("$ONLY_INSTANCE")
fi

restore_one() {
  local db="$1"
  local src="${BACKUP_ROOT}/${db}"
  local restore="${MONGORESTORE_BIN:-mongorestore}"
  if [ "$DRY_RUN" -eq 0 ]; then
    restore="$(mongorestore_bin)"
  fi
  if [ ! -d "$src" ] && [ "$DRY_RUN" -eq 0 ]; then
    die "falta dump per $db a $src"
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    log "[dry-run] $restore $(mongo_host_arg) $(mongo_auth_args) --drop $src"
    return
  fi
  log "Restore $db des de $src"
  # shellcheck disable=SC2086
  "$restore" $(mongo_host_arg) $(mongo_auth_args) --drop "$src"
}

for instance in "${instances[@]}"; do
  while IFS= read -r db; do
    restore_one "$db"
  done < <(max_migrate_dbs_for_instance "$instance")
done

if [ "$DRY_RUN" -eq 0 ] && [ "$SKIP_VERIFY" -eq 0 ]; then
  log "Verificant comptes..."
  for instance in "${instances[@]}"; do
    python3 "${SCRIPT_DIR}/verify-counts.py" \
      --host "${MONGO_HOST}" --port "${MONGO_PORT}" \
      --instance "$instance" \
      ${MONGO_USER:+--username "$MONGO_USER"} \
      ${MONGO_PASS:+--password "$MONGO_PASS"} \
      ${MONGO_AUTHDB:+--authdb "$MONGO_AUTHDB"}
  done
fi

log "Restore complet"
