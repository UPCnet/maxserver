#!/usr/bin/env bash
# Recompila greenlet+gevent al venv Py2.7 del buildout (arm64: evita segfault per wheels incompatibles).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -x bin/python ]]; then
  PYTHON="$ROOT/bin/python"
elif [[ -x bin/test ]]; then
  PYTHON="$(head -1 bin/test | sed 's/^#!//')"
else
  echo "ERROR: executa buildout abans (falta bin/test)." >&2
  exit 1
fi

PIP="${PYTHON%python}pip"
if [[ ! -x "$PIP" ]]; then
  PIP="$(dirname "$PYTHON")/pip"
fi

echo "Recompilant greenlet==0.4.17 i gevent==1.4.0 amb $PYTHON ..."
"$PIP" install --force-reinstall --no-binary greenlet --no-binary gevent \
  'greenlet==0.4.17' 'gevent==1.4.0'

echo "Verificant import gevent..."
"$PYTHON" -c "import gevent; from gevent.monkey import patch_all; patch_all(); print('gevent OK')"

echo "Prova ràpida: ./bin/test -m max.tests.test_dates"
