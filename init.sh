#!/usr/bin/env bash
# init.sh — Verificación del arnés (raíz + puertas de paquetes si existen)
set -u
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'; NC='\033[0m'
ok()   { printf "${GREEN}[OK]${NC}    %s\n" "$1"; }
warn() { printf "${YELLOW}[WARN]${NC}  %s\n" "$1"; }
fail() { printf "${RED}[FAIL]${NC}  %s\n" "$1"; }

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
EXIT_CODE=0

HARNESS_CONFIG="$ROOT/.harness/config.json"
LAYOUT="unified"
if [ -f "$HARNESS_CONFIG" ]; then
  LAYOUT="$(node -e "const c=require(process.argv[1]); console.log(c.layout||'unified')" "$HARNESS_CONFIG" 2>/dev/null || echo unified)"
fi

echo "── 1. Herramientas base ────────────────────────────────"
for cmd in node git; do
  if command -v "$cmd" >/dev/null 2>&1; then ok "$cmd -> $($cmd --version 2>&1 | head -1)"; else warn "$cmd no encontrado"; fi
done
command -v pnpm >/dev/null 2>&1 && ok "pnpm -> $(pnpm --version)" || warn "pnpm no instalado (opcional hasta scaffold de código)"

echo ""
echo "── 2. Archivos base del arnés (raíz) ───────────────────"
for f in AGENTS.md CURSOR.md feature_list.json progress/current.md docs/architecture.md docs/conventions.md docs/verification.md CHECKPOINTS.md specs/PROJECT.md; do
  if [ -f "$f" ]; then ok "Existe $f"; else fail "Falta $f"; EXIT_CODE=1; fi
done

if [ -f "$HARNESS_CONFIG" ]; then
  ok "Existe .harness/config.json (layout: $LAYOUT)"
else
  warn "Falta .harness/config.json (projecte creat abans del layout?)"
fi

echo ""
echo "── 3. feature_list.json ────────────────────────────────"
node - <<'NODE'
const fs = require('fs');
const path = 'feature_list.json';
const valid = new Set(['pending', 'spec_ready', 'in_progress', 'done', 'blocked']);
try {
  const data = JSON.parse(fs.readFileSync(path, 'utf8'));
  const packages = new Set(data.packages || []);
  const inProgress = data.features.filter((f) => f.status === 'in_progress');
  if (inProgress.length > 1) {
    console.log(`[FAIL]  ${inProgress.length} features in_progress (máximo 1)`);
    process.exit(1);
  }
  for (const f of data.features) {
    if (!valid.has(f.status)) {
      console.log(`[FAIL]  Estado inválido feature ${f.id}: ${f.status}`);
      process.exit(1);
    }
    if (f.package != null && packages.size > 0 && !packages.has(f.package)) {
      console.log(`[FAIL]  package inválido feature ${f.id}: ${f.package} (no está en packages[])`);
      process.exit(1);
    }
  }
  const pkgNote = packages.size
    ? `[OK]    feature_list.json (${data.features.length} features, packages: ${[...packages].join(', ')})`
    : `[OK]    feature_list.json (${data.features.length} features, packages: pendiente — define en specs/PROJECT.md)`;
  console.log(pkgNote);
} catch (e) {
  console.log(`[FAIL]  feature_list.json: ${e.message}`);
  process.exit(1);
}
NODE
[ $? -ne 0 ] && EXIT_CODE=1

echo ""
echo "── 4. Submódulos (multi-submodules) ─────────────────────"
if [ "$LAYOUT" = "pending" ]; then
  ok "Layout pending — capes pendent d'apply-packages.sh (normal després de create-project sense --packages)"
elif [ "$LAYOUT" = "multi-submodules" ]; then
  if [ -f .gitmodules ]; then
    ok "Existe .gitmodules"
    if command -v git >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
      if git submodule update --init --recursive 2>/dev/null; then
        ok "Submódulos inicializados"
      else
        warn "Submódulos pendientes — usa: ./scripts/scaffold-submodule.sh <pkg> <url>"
      fi
    else
      warn "No es un repo git — submódulos sin inicializar"
    fi
  else
    warn "Falta .gitmodules (layout multi-submodules)"
  fi
else
  ok "Layout $LAYOUT — sin submódulos"
fi

echo ""
echo "── 5. Puertas por paquete ──────────────────────────────"
read_harness_packages() {
  node - <<'NODE'
const fs = require('fs');
const fl = JSON.parse(fs.readFileSync('feature_list.json', 'utf8'));
let roots = {};
const cfgPath = '.harness/config.json';
if (fs.existsSync(cfgPath)) {
  const cfg = JSON.parse(fs.readFileSync(cfgPath, 'utf8'));
  roots = cfg.packageRoots || {};
}
const packages = fl.packages || [];
if (!packages.length) process.exit(0);
for (const pkg of packages) {
  const rel = roots[pkg] || pkg;
  console.log(`${pkg}\t${rel}`);
}
NODE
}

PKG_LINES="$(read_harness_packages)"
if [ -z "$PKG_LINES" ]; then
  warn "Sin paquetes en feature_list.json — normal en template nuevo; el architect los define en specs/PROJECT.md"
else
  while IFS=$'\t' read -r pkg rel; do
    [ -n "$pkg" ] || continue
    # infra (package root ".") comparte init.sh amb l'arrel — evitar recursió infinita
    if [ "$rel" = "." ] || [ "$rel" = "./" ]; then
      echo ""
      echo "  ▸ $pkg ($rel)"
      ok "Gate a l'arrel (sense init.sh de package)"
      continue
    fi
    pkg_path="$ROOT/$rel"
    echo ""
    echo "  ▸ $pkg ($rel)"
    if [ -x "$pkg_path/init.sh" ]; then
      if (cd "$pkg_path" && ./init.sh); then ok "$rel/init.sh pasó"; else fail "$rel/init.sh falló"; EXIT_CODE=1; fi
    elif [ -d "$pkg_path" ]; then
      if [ "$LAYOUT" = "multi-submodules" ] && [ ! -e "$pkg_path/.git" ]; then
        warn "$rel/ existe pero el submòdul no està enllaçat — ./scripts/scaffold-submodule.sh $pkg <url>"
      else
        warn "$rel/ existe pero no tiene init.sh ejecutable"
      fi
    else
      warn "$rel/ aún no existe — scaffold cuando toque implementar"
    fi
  done <<< "$PKG_LINES"
fi

echo ""
echo "── 6. Resumen ──────────────────────────────────────────"
if [ $EXIT_CODE -eq 0 ]; then
  ok "Entorno listo. Siguiente paso: en Cursor Agent → «define el spec del proyecto»."
else
  fail "Entorno NO listo. Corrige antes de avanzar."
fi
exit $EXIT_CODE
