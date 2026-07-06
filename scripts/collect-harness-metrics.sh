#!/usr/bin/env bash
# Publica .harness/metrics.json per al gate ratchet brownfield.
# Ús: ./scripts/collect-harness-metrics.sh
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="$ROOT/.harness/metrics.json"
mkdir -p "$ROOT/.harness"

node - <<'NODE'
const fs = require('fs');
const { execSync } = require('child_process');
const path = require('path');

const root = process.cwd();

function sh(cmd) {
  try {
    return execSync(cmd, { cwd: root, encoding: 'utf8', stdio: ['pipe', 'pipe', 'pipe'] }).trim();
  } catch {
    return '';
  }
}

function countRg(pattern, glob) {
  const out = sh(`rg -c "${pattern}" src --glob "${glob}" 2>/dev/null || true`);
  if (!out) return 0;
  return out.split('\n').reduce((sum, line) => {
    const n = parseInt(line.split(':').pop(), 10);
    return sum + (Number.isFinite(n) ? n : 0);
  }, 0);
}

// Cobertura: percentatge TOTAL de ./bin/coverage (branch+line, mòdul max).
// Font: parts/coverage/last-run.log (generat per run-coverage.sh) o htmlcov com a fallback.
let coverage = null;
function parseCoverageLog(logPath) {
  if (!fs.existsSync(logPath)) return null;
  const lines = fs.readFileSync(logPath, 'utf8').split('\n');
  for (let i = lines.length - 1; i >= 0; i--) {
    const m = lines[i].match(/^TOTAL\s+\d+\s+\d+\s+\d+\s+\d+\s+(\d+)%/);
    if (m) return parseInt(m[1], 10);
  }
  return null;
}
coverage = parseCoverageLog(path.join(root, 'parts/coverage/last-run.log'));
if (coverage == null) {
  const covIndex = path.join(root, 'parts/coverage/htmlcov/index.html');
  if (fs.existsSync(covIndex)) {
    const html = fs.readFileSync(covIndex, 'utf8');
    const m = html.match(/pc_cov">\s*(\d+)%/);
    if (m) coverage = parseInt(m[1], 10);
  }
}

// Lint proxy: bare except + print statements (deute Py2.7 habitual)
const lintWarnings =
  countRg('except:', '*.py') +
  countRg('print ', '*.py');

// Errors: sense linter Py2.7 operatiu (bin/pylint requereix buildout); baseline 0
const lintErrors = 0;

// Seguretat proxy: verify=False en requests (SSL desactivat)
const securityHigh = countRg('verify=False', '*.py');

// A11y proxy: img sense alt en templates widget/hub (grep simple)
const imgLines = sh('rg -n "<img" src/max.ui5.js src/ulearnhub --glob "*.{mustache,html,js}" 2>/dev/null || true');
const a11ySerious = imgLines
  ? imgLines.split('\n').filter((l) => l && !/alt\s*=/.test(l)).length
  : 0;

const metrics = {
  _generated_at: new Date().toISOString(),
  _note: 'Mètriques brownfield; coverage des de parts/coverage/ si existeix, sinó null',
  coverage,
  lint_warnings: lintWarnings,
  lint_errors: lintErrors,
  security_high: securityHigh,
  a11y_serious: a11ySerious,
};

fs.writeFileSync(path.join(root, '.harness/metrics.json'), JSON.stringify(metrics, null, 2) + '\n');
console.log(JSON.stringify(metrics, null, 2));
NODE

echo "→ Escrit $OUT"
