#!/usr/bin/env bash
# Validació post-upgrade MongoDB 8.x — RF-11, §10.6
set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

HOST="${1:-${MONGO_HOST:-localhost}}"
PORT="${MONGO_PORT:-27017}"
REQUIRE_FCV="${REQUIRE_FCV:-0}"
MIN_MAJOR="${MIN_MONGO_MAJOR:-8}"

usage() {
  cat <<'EOF'
Usage: upgrade-check.sh [HOST]

  REQUIRE_FCV=1     Exigeix featureCompatibilityVersion 8.0
  MIN_MONGO_MAJOR=8 Versió major mínima (default 8)
  MONGO_USER/PASS   Auth opcional
  MONGO_CONTAINER   Contenidor docker si mongosh no està al host
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

log "Ping ${HOST}:${PORT}..."
mongosh_eval "db.adminCommand({ ping: 1 })" >/dev/null || die "ping fallit"

version="$(mongosh_eval "db.version()" | tr -d '\r' | tail -1)"
log "Versió servidor: $version"
major="${version%%.*}"
if [ "$major" -lt "$MIN_MAJOR" ]; then
  die "versió $version < major mínim $MIN_MAJOR"
fi

fcv_raw="$(mongosh_eval "db.adminCommand({ getParameter: 1, featureCompatibilityVersion: 1 })" 2>/dev/null || true)"
if [ -n "$fcv_raw" ]; then
  log "FCV: $fcv_raw"
  if [ "$REQUIRE_FCV" = "1" ] && ! echo "$fcv_raw" | grep -qE '8\.0|version.*8'; then
    die "FCV no és 8.0 (REQUIRE_FCV=1)"
  fi
else
  log "FCV: (no disponible — cluster sense auth admin o versió antiga)"
fi

log "OK — upgrade-check passat"
