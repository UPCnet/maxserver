#!/usr/bin/env bash
# stop — verificación ./init.sh al terminar el agente (equivalente al hook Stop de Claude Code)
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOG="/tmp/harness_init.log"

if [ ! -x "$ROOT/init.sh" ]; then
  exit 0
fi

if "$ROOT/init.sh" >"$LOG" 2>&1; then
  exit 0
fi

TAIL=$(tail -25 "$LOG" 2>/dev/null | sed 's/"/\\"/g' | tr '\n' ' ')
# followup_message: pide al agente corregir antes de dar por cerrada la sesión
printf '%s\n' "{\"followup_message\": \"[harness] ./init.sh falló al cerrar. Corrige los errores y vuelve a ejecutar ./init.sh. Log: $LOG Últimas líneas: $TAIL\"}"
exit 0
