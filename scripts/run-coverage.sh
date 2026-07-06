#!/usr/bin/env bash
# Preconditions + ./bin/coverage (727 tests d'integració requereixen MongoDB).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

"$ROOT/scripts/start-test-mongo.sh"
"$ROOT/scripts/fix-gevent-py27.sh" >/dev/null 2>&1 || true

echo "Executant ./bin/coverage (pot trigar diversos minuts)..."
mkdir -p "$ROOT/parts/coverage"
exec "$ROOT/bin/coverage" "$@" 2>&1 | tee "$ROOT/parts/coverage/last-run.log"
