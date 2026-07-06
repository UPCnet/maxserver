#!/usr/bin/env bash
# init-brownfield.sh — Gate complet per a projectes en mode brownfield.
#
# NO substitueix init.sh (greenfield): l'EMBOLCALLA.
#   1. Verificació de governança → ./init.sh (sense modificar)
#   2. Ratchet de no-regressió   → scripts/harness-baseline.py check
#
# Ús (projectes adoptats amb adopt-harness.sh): substitueix ./init.sh per aquest
# script al CI i abans de tancar features. Veure recursos/HARNESS-BROWNFIELD.md (§7).
set -u
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'; CYAN='\033[0;36m'; NC='\033[0m'
ok()   { printf "${GREEN}[OK]${NC}    %s\n" "$1"; }
warn() { printf "${YELLOW}[WARN]${NC}  %s\n" "$1"; }
fail() { printf "${RED}[FAIL]${NC}  %s\n" "$1"; }
info() { printf "${CYAN}→${NC} %s\n" "$1"; }

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
EXIT_CODE=0

# ── A. Governança (arnés base, sense modificar) ─────────────
if [ -x "$ROOT/init.sh" ]; then
  "$ROOT/init.sh" || EXIT_CODE=1
else
  fail "Falta init.sh — l'arnés base no està instal·lat"
  EXIT_CODE=1
fi

# ── B. Ratchet (no-regressió vs baseline) ───────────────────
echo ""
echo "══ Ratchet brownfield (no empitjorar el baseline) ══════"
if [ ! -f "$ROOT/.harness/baseline.json" ]; then
  warn "Sense .harness/baseline.json — executa adopt-harness.sh (mode observació)"
elif [ ! -x "$ROOT/scripts/harness-baseline.py" ] && ! command -v python3 >/dev/null 2>&1; then
  warn "python3 no disponible — no es pot avaluar el ratchet"
else
  python3 "$ROOT/scripts/harness-baseline.py" --root "$ROOT" check || EXIT_CODE=1
fi

echo ""
if [ $EXIT_CODE -eq 0 ]; then
  ok "Gate brownfield verd (governança + ratchet)."
else
  fail "Gate brownfield NO verd. Corregeix abans de tancar la feature."
fi
exit $EXIT_CODE
