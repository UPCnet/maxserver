#!/usr/bin/env bash
# Smoke lectura — valida documents esperats post-restore (U3 parcial, sense OAuth).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

INSTANCE="${INSTANCE:-abacus}"
STAGING_HOST="${STAGING_HOST:-127.0.0.1}"
MONGO_PORT="${MONGO_PORT:-${MONGO_HOST_PORT:-27018}}"

usage() {
  cat <<EOF
Usage: smoke-pilot-read.sh [--instance NAME]

Valida lectura de documents crítics després del restore local (RF-2 ampliat).
No requereix stack OAuth — només mongosh contra Mongo restaurada.

Variables: INSTANCE (default: abacus), STAGING_HOST, MONGO_PORT, MONGO_CONTAINER

Exemple:
  ./scripts/migrate-mongo/smoke-pilot-read.sh --instance abacus
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --instance)
      INSTANCE="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "opció desconeguda: $1"
      ;;
  esac
done

MAX_DB="max_${INSTANCE}"
OSIRIS_DB="osiris_${INSTANCE}"

log "Smoke lectura — ${INSTANCE} @ ${STAGING_HOST}:${MONGO_PORT}"

mongosh_eval() {
  local js="$1"
  local db="${2:-}"
  local msh
  msh="$(mongosh_bin)"
  if [[ "$msh" == docker:* ]]; then
    local container="${msh#docker:}"
    if [[ -n "$db" ]]; then
      docker exec "$container" mongosh --quiet "$db" --eval "$js"
    else
      docker exec "$container" mongosh --quiet --eval "$js"
    fi
  else
    if [[ -n "$db" ]]; then
      "$msh" --quiet "mongodb://${STAGING_HOST}:${MONGO_PORT}/${db}" --eval "$js"
    else
      "$msh" --quiet "mongodb://${STAGING_HOST}:${MONGO_PORT}" --eval "$js"
    fi
  fi
}

assert_gt_zero() {
  local label="$1"
  local count="$2"
  if [[ ! "$count" =~ ^[0-9]+$ ]] || [[ "$count" -le 0 ]]; then
    die "${label}: esperat >0, obtingut '${count}'"
  fi
  log "  OK ${label}: ${count}"
}

# Comptes mínims
users="$(mongosh_eval "db.users.countDocuments()" "$MAX_DB" | tr -d '\r' | tail -1)"
activity="$(mongosh_eval "db.activity.countDocuments()" "$MAX_DB" | tr -d '\r' | tail -1)"
contexts="$(mongosh_eval "db.contexts.countDocuments()" "$MAX_DB" | tr -d '\r' | tail -1)"
osiris_tokens="$(mongosh_eval "db.tokens.countDocuments()" "$OSIRIS_DB" | tr -d '\r' | tail -1)"

assert_gt_zero "${MAX_DB}.users" "$users"
assert_gt_zero "${MAX_DB}.activity" "$activity"
assert_gt_zero "${MAX_DB}.contexts" "$contexts"
assert_gt_zero "${OSIRIS_DB}.tokens" "$osiris_tokens"

# Spot checks — usuaris/contexts coneguts del pilot abacus PRE
sample_user="$(mongosh_eval "db.users.findOne({}, {username:1, displayName:1, _id:0})" "$MAX_DB")"
if [[ -z "$sample_user" || "$sample_user" == "null" ]]; then
  die "cap usuari llegible a ${MAX_DB}.users"
fi
log "  OK sample user: ${sample_user}"

sample_ctx="$(mongosh_eval "db.contexts.findOne({}, {displayName:1, hash:1, url:1, _id:0})" "$MAX_DB")"
if [[ -z "$sample_ctx" || "$sample_ctx" == "null" ]]; then
  die "cap context llegible a ${MAX_DB}.contexts"
fi
log "  OK sample context: ${sample_ctx}"

restricted_count="$(mongosh_eval "db.tokens.countDocuments({username:'restricted'})" "$OSIRIS_DB" | tr -d '\r' | tail -1)"
log "  INFO osiris tokens 'restricted': ${restricted_count}"

log "OK — smoke lectura ${INSTANCE} passat (U3 parcial; OAuth/avatar pendent)"
