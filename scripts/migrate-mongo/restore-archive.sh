#!/usr/bin/env bash
# Restore des d'un fitxer mongodump --archive (format estàndard PRE/PRO infra).
# Ex.: mongodbmax-pre-20260629 (totes les DBs; filtrar per tenant amb --instance / --pre / --all)
set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

ARCHIVE=""
DRY_RUN=0
USE_DOCKER=0
RESTORE_ALL=0
RESTORE_PRE=0
DROP=1
SKIP_VERIFY=0
INSTANCES=()

MONGO_IMAGE="${MONGO_DOCKER_IMAGE:-mongo:8.0.9}"
STAGING_HOST="${STAGING_HOST:-127.0.0.1}"
MONGO_PORT="${MONGO_PORT:-${MONGO_HOST_PORT:-27018}}"

usage() {
  cat <<'EOF'
Usage: restore-archive.sh --archive PATH [options]

  --archive PATH       Fitxer mongodump --archive (obligatori)
  --instance NAME      Només tenant (repetable: abacus, unite, …)
  --pre                6 tenants PRE (§6.3 PROJECT.md)
  --all                12 tenants PRO (§6.1)
  --dry-run            Mostra nsInclude sense restaurar
  --no-drop            No passar --drop a mongorestore
  --docker             mongorestore dins contenidor (recomanat local sense tools)
  --skip-verify        No cridar verify-counts després

Destí per defecte: STAGING_HOST=127.0.0.1 MONGO_PORT=27018 (max-platform mongo)

Exemples:
  restore-archive.sh --archive ~/Downloads/mongodbmax-pre-20260629 --instance abacus --docker
  restore-archive.sh --archive /backup/mongodbmax-pro-20260701 --pre --docker
  restore-archive.sh --archive /backup/mongodbmax-pro-20260701 --all --docker
EOF
}

while [ $# -gt 0 ]; do
  if is_blank_arg "$1"; then shift; continue; fi
  case "$1" in
    --archive) ARCHIVE="$2"; shift 2 ;;
    --instance) INSTANCES+=("$2"); shift 2 ;;
    --pre) RESTORE_PRE=1; shift ;;
    --all) RESTORE_ALL=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --no-drop) DROP=0; shift ;;
    --docker) USE_DOCKER=1; shift ;;
    --skip-verify) SKIP_VERIFY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "opció desconeguda: $1" ;;
  esac
done

[ -n "$ARCHIVE" ] || die "cal --archive PATH"
[ -f "$ARCHIVE" ] || die "no existeix l'arxiu: $ARCHIVE"

resolve_instances() {
  if [ "$RESTORE_ALL" -eq 1 ]; then
    INSTANCES=("${MAX_MIGRATE_INSTANCES[@]}")
  elif [ "$RESTORE_PRE" -eq 1 ]; then
    INSTANCES=("${MAX_MIGRATE_PRE_INSTANCES[@]}")
  elif [ "${#INSTANCES[@]}" -eq 0 ]; then
    die "cal --instance NAME, --pre o --all"
  fi
}

build_ns_include() {
  local instance db
  NS_INCLUDES=()
  for instance in "${INSTANCES[@]}"; do
    while IFS= read -r db; do
      NS_INCLUDES+=("--nsInclude=${db}.*")
    done < <(max_migrate_dbs_for_instance "$instance")
  done
}

NS_INCLUDES=()

run_mongorestore() {
  local archive_abs
  archive_abs="$(cd "$(dirname "$ARCHIVE")" && pwd)/$(basename "$ARCHIVE")"
  local archive_dir archive_file
  archive_dir="$(dirname "$archive_abs")"
  archive_file="$(basename "$archive_abs")"

  local restore_args=(--archive="/backup/${archive_file}")
  if [ "$USE_DOCKER" -eq 0 ]; then
    restore_args=(--archive="$archive_abs")
  fi
  [ "$DROP" -eq 1 ] && restore_args+=(--drop)
  [ "$DRY_RUN" -eq 1 ] && restore_args+=(--dryRun)
  restore_args+=("${NS_INCLUDES[@]}")

  if [ "$USE_DOCKER" -eq 1 ]; then
    local container="${MONGO_CONTAINER:-}"
    if [ -z "$container" ]; then
      container="$(docker ps --format '{{.Names}}' | grep -E 'mongo-1$' | head -1 || true)"
    fi
    [ -n "$container" ] || die "mongo docker no en marxa — docker compose up -d mongo"

    if [ -n "${MONGO_USER:-}" ]; then
      restore_args+=(
        -u "$MONGO_USER" -p "$MONGO_PASS"
        --authenticationDatabase "${MONGO_AUTHDB:-admin}"
      )
    fi

    log "mongorestore via docker (network container:${container})"
    docker run --rm \
      --network "container:${container}" \
      -v "${archive_dir}:/backup:ro" \
      "$MONGO_IMAGE" \
      mongorestore "${restore_args[@]}"
  else
    local restore
    restore="$(mongorestore_bin)"
    log "mongorestore → ${STAGING_HOST}:${MONGO_PORT}"
    # shellcheck disable=SC2086
    "$restore" \
      $(mongo_host_arg "$STAGING_HOST") \
      $(mongo_auth_args) \
      "${restore_args[@]}"
  fi
}

resolve_instances
build_ns_include

log "Archive: $ARCHIVE"
log "Tenants (${#INSTANCES[@]}): ${INSTANCES[*]}"
log "DB namespaces: $((${#NS_INCLUDES[@]})) filtres nsInclude"

run_mongorestore

if [ "$DRY_RUN" -eq 1 ]; then
  log "Dry-run complet"
  exit 0
fi

if [ "$SKIP_VERIFY" -eq 0 ]; then
  export HOST="$STAGING_HOST"
  export PORT="$MONGO_PORT"
  for instance in "${INSTANCES[@]}"; do
    log "verify-counts $instance"
    python3 "${SCRIPT_DIR}/verify-counts.py" \
      --instance "$instance" \
      --host "$STAGING_HOST" \
      --port "$MONGO_PORT" \
      ${MONGO_USER:+--username "$MONGO_USER"} \
      ${MONGO_PASS:+--password "$MONGO_PASS"} \
      ${MONGO_AUTHDB:+--authdb "$MONGO_AUTHDB"}
  done
fi

log "Restore archive complet"
