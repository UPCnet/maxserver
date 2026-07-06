#!/usr/bin/env bash
# Pilot local: restore des d'arxiu --archive o carpetes dump.
set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

INSTANCE="${INSTANCE:-abacus}"
ARCHIVE=""
BACKUP_ROOT=""
SKIP_RESTORE=0
BASELINE=""
RESTORE_PRE=0
RESTORE_ALL=0

usage() {
  cat <<EOF
Usage: local-pilot.sh [options]

  --instance NAME       Default: abacus (ignorat si --pre / --all)
  --archive PATH        Fitxer mongodump --archive (format infra)
  --backup-root PATH    Dump per carpetes (legacy restore-staging.sh)
  --pre                 6 tenants PRE
  --all                 12 tenants PRO
  --baseline PATH       JSON counts per verify-counts
  --skip-restore        Només upgrade-check + verify

Exemple (fitxer rebut d'infra):
  local-pilot.sh --archive ~/Downloads/mongodbmax-pre-20260629 --instance abacus
EOF
}

while [ $# -gt 0 ]; do
  if is_blank_arg "$1"; then shift; continue; fi
  case "$1" in
    --instance) INSTANCE="$2"; shift 2 ;;
    --archive) ARCHIVE="$2"; shift 2 ;;
    --backup-root) BACKUP_ROOT="$2"; shift 2 ;;
    --baseline) BASELINE="$2"; shift 2 ;;
    --pre) RESTORE_PRE=1; shift ;;
    --all) RESTORE_ALL=1; shift ;;
    --skip-restore) SKIP_RESTORE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "opció desconeguda: $1" ;;
  esac
done

export STAGING_HOST="${STAGING_HOST:-127.0.0.1}"
export MONGO_PORT="${MONGO_HOST_PORT:-27018}"
unset MONGO_USER MONGO_PASS MONGO_AUTHDB

log "Pilot local — mongo=${STAGING_HOST}:${MONGO_PORT}"

if ! command -v docker >/dev/null 2>&1; then
  die "cal Docker per max-platform mongo"
fi

if ! docker ps --format '{{.Names}}' | grep -qE 'mongo'; then
  log "Arrenca mongo: cd max-platform && docker compose up -d mongo"
  die "contenidor mongo no en marxa"
fi

"${SCRIPT_DIR}/upgrade-check.sh" "$STAGING_HOST"

INSTANCES=("$INSTANCE")
if [ "$RESTORE_PRE" -eq 1 ]; then
  INSTANCES=("${MAX_MIGRATE_PRE_INSTANCES[@]}")
elif [ "$RESTORE_ALL" -eq 1 ]; then
  INSTANCES=("${MAX_MIGRATE_INSTANCES[@]}")
fi

if [ "$SKIP_RESTORE" -eq 0 ]; then
  if [ -n "$ARCHIVE" ]; then
    restore_args=(--archive "$ARCHIVE" --docker --skip-verify)
    [ "$RESTORE_PRE" -eq 1 ] && restore_args+=(--pre)
    [ "$RESTORE_ALL" -eq 1 ] && restore_args+=(--all)
    if [ "$RESTORE_PRE" -eq 0 ] && [ "$RESTORE_ALL" -eq 0 ]; then
      restore_args+=(--instance "$INSTANCE")
    fi
    "${SCRIPT_DIR}/restore-archive.sh" "${restore_args[@]}"
  elif [ -n "$BACKUP_ROOT" ]; then
    "${SCRIPT_DIR}/restore-staging.sh" \
      --backup-root "$BACKUP_ROOT" \
      --instance "$INSTANCE" \
      --skip-verify
  else
    die "cal --archive PATH o --backup-root"
  fi
fi

for inst in "${INSTANCES[@]}"; do
  verify_args=(
    python3 "${SCRIPT_DIR}/verify-counts.py"
    --instance "$inst"
    --host "$STAGING_HOST"
    --port "$MONGO_PORT"
  )
  if [ -n "$BASELINE" ] && [ "$RESTORE_PRE" -eq 0 ] && [ "$RESTORE_ALL" -eq 0 ]; then
    verify_args+=(--baseline "$BASELINE")
  fi
  "${verify_args[@]}"
done

if [ "$RESTORE_PRE" -eq 0 ] && [ "$RESTORE_ALL" -eq 0 ]; then
  INSTANCE="$INSTANCE" "${SCRIPT_DIR}/smoke-pilot-read.sh" --instance "$INSTANCE"
fi

log "Pilot local complet"
log "Doc: docs/migrate-mongo-local-pilot.md"
