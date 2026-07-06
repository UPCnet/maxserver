#!/usr/bin/env bash
# rsync var/avatars + var/repository per instància everdell → staging.
set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

DRY_RUN=0
ONLY_INSTANCE=""
EVERDELL_HOST="${EVERDELL_HOST:-everdell.upc.edu}"
STAGING_HOST="${STAGING_HOST:-staging.upc.edu}"
REMOTE_BASE="${REMOTE_BASE:-/var/maxserver}"

usage() {
  cat <<'EOF'
Usage: copy-files.sh [options]

  --dry-run              Mostra rsync sense copiar
  --instance NAME        Només un tenant
  --everdell-host HOST   Default: everdell.upc.edu
  --staging-host HOST    Destí SSH/rsync
  --remote-base PATH     Default: /var/maxserver

Copia var/avatars/ i var/repository/ per instància:
  ${EVERDELL}:${REMOTE_BASE}/${INSTANCE}/var/{avatars,repository}/
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --instance) ONLY_INSTANCE="$2"; shift 2 ;;
    --everdell-host) EVERDELL_HOST="$2"; shift 2 ;;
    --staging-host) STAGING_HOST="$2"; shift 2 ;;
    --remote-base) REMOTE_BASE="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "opció desconeguda: $1" ;;
  esac
done

instances=("${MAX_MIGRATE_INSTANCES[@]}")
if [ -n "$ONLY_INSTANCE" ]; then
  instances=("$ONLY_INSTANCE")
fi

RSYNC_OPTS=(-avz)
if [ "$DRY_RUN" -eq 1 ]; then
  RSYNC_OPTS+=(-n --itemize-changes)
fi

sync_dir() {
  local instance="$1"
  local subdir="$2"
  local src="${EVERDELL_HOST}:${REMOTE_BASE}/${instance}/var/${subdir}/"
  local dst="${STAGING_HOST}:${REMOTE_BASE}/${instance}/var/${subdir}/"
  log "rsync ${src} → ${dst}"
  rsync "${RSYNC_OPTS[@]}" "$src" "$dst"
}

for instance in "${instances[@]}"; do
  sync_dir "$instance" avatars
  sync_dir "$instance" repository
done

log "copy-files complet"
