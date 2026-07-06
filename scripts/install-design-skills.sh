#!/usr/bin/env bash
# install-design-skills.sh — Instal·la Impeccable + UI UX Pro Max per al lead-designer
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; NC='\033[0m'
info() { printf "${CYAN}→${NC} %s\n" "$1"; }
ok()   { printf "${GREEN}[OK]${NC}    %s\n" "$1"; }
fail() { printf "${RED}[FAIL]${NC}  %s\n" "$1" >&2; exit 1; }

IMPECCABLE_ONLY=0
UUPM_ONLY=0

usage() {
  cat <<'EOF'
install-design-skills.sh — Skills de disseny per lead-designer

Opcions:
  --impeccable-only   Només Impeccable (pbakaus/impeccable)
  --uupm-only         Només UI UX Pro Max (nextlevelbuilder/ui-ux-pro-max-skill)
  -h, --help          Aquesta ajuda

Sense opcions: instal·la les dues skills al projecte actual.
Després: recarrega Cursor (Agent Skills activades).
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --impeccable-only) IMPECCABLE_ONLY=1; shift ;;
    --uupm-only) UUPM_ONLY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Opció desconeguda: $1" ;;
  esac
done

if [[ $IMPECCABLE_ONLY -eq 1 && $UUPM_ONLY -eq 1 ]]; then
  fail "No pots combinar --impeccable-only i --uupm-only"
fi

install_impeccable() {
  info "Instal·lant Impeccable…"
  if command -v npx >/dev/null 2>&1; then
    npx --yes impeccable@latest skills install
    ok "Impeccable instal·lat (comprova .cursor/skills/ o .agents/skills/)"
  else
    fail "Cal npx (Node.js) per instal·lar Impeccable"
  fi
}

install_uupm() {
  info "Instal·lant UI UX Pro Max…"
  if ! command -v python3 >/dev/null 2>&1; then
    fail "Cal python3 per UI UX Pro Max (brew install python3)"
  fi
  if command -v npx >/dev/null 2>&1; then
    npx --yes uipro-cli@latest init --ai cursor
    ok "UI UX Pro Max instal·lat (comprova .cursor/skills/)"
  else
    fail "Cal npx (Node.js) per uipro-cli"
  fi
}

echo ""
echo "══ Design skills (lead-designer) ══════════════════════"

if [[ $IMPECCABLE_ONLY -eq 1 ]]; then
  install_impeccable
elif [[ $UUPM_ONLY -eq 1 ]]; then
  install_uupm
else
  install_impeccable
  install_uupm
fi

echo ""
ok "Ponts del harness: .agents/skills/impeccable/ + .agents/skills/ui-ux-pro-max/"
info "Agent: .cursor/agents/lead-designer.md"
info "Recarrega Cursor després d'instal·lar."
