# BASELINE — Registre de deute i fotografia de salut

> Fotografia de salut del stack MAX legacy (brownfield). Gate **ratchet** actiu des de 2026-06-25.
> Mètriques publicades a `.harness/metrics.json` via `./scripts/collect-harness-metrics.sh`.

- **Commit fotografiat:** `7f4b846`
- **Data:** 2026-06-25
- **Estat del gate:** `ratchet` (no empitjorar)

## 1. Salut mesurable (→ `.harness/baseline.json`)

| Dimensió | Valor actual | Llindar baseline | Eina / com es mesura |
|----------|--------------|------------------|----------------------|
| Cobertura de tests | **89%** | `coverage_min: 89` | `./bin/coverage` — 727 tests, ~3 min; requereix MongoDB (`./scripts/start-test-mongo.sh`) |
| Lint (warnings) | **222** | `lint_max_warnings: 222` | `./scripts/collect-harness-metrics.sh` — proxy: `except:` + `print` a `src/**/*.py` |
| Lint (errors) | **0** | `lint_max_errors: 0` | Pylint via `bin/pylint` (jenkins.cfg) — no executat; baseline 0 |
| Vulnerabilitats high/critical | **39** | `security_max_high: 39` | Proxy estàtic: ocurrències `verify=False` a `src/**/*.py` (SSL desactivat). Pendent `pip-audit` deps |
| Issues a11y serious (UI) | **0** | `a11y_max_serious: 0` | Proxy: `<img` sense `alt` a templates max.ui5.js / ulearnhub. Audit WCAG complet pendent |

**Inventari codi (referència):**

| Recurs | Quantitat |
|--------|-----------|
| Fitxers Python `src/` | 376 |
| Fitxers test `test*.py` | 66 |
| Fitxers JS widget `max.ui5.js/src/` | 431 |

**Test runner (Py2.7):**

Fix aplicat: `zope.exceptions = 4.6` a `versions.cfg` (evita SyntaxError de f-strings en Py2.7).
Després de `./bin/buildout -N -c devel-new.cfg install test coverage`, `./bin/test` arrenca sense error.

| Comanda | Notes |
|---------|-------|
| `./bin/test -m max.tests.test_dates` | Unit tests sense Mongo (12 tests) |
| `./scripts/start-test-mongo.sh` | **Prerequisit** — MongoDB Docker per tests d'integració |
| `./bin/coverage` | 727 tests — **requereix MongoDB** a `mongodb://localhost` (db `tests`) |
| `./scripts/run-coverage.sh` | Arrenca Mongo + gevent fix + `./bin/coverage` |

**Atenció:** `-m max.max.tests…` retorna **0 tests** — el mòdul correcte és `max.tests.*` (test-path = `src/max`).

Si `./bin/coverage` es queda a `1/727`, normalment **MongoDB no està en marxa** (pymongo espera connexió a `localhost:27017`). Ctrl+C mostra stack a `loadCloudAPISettings` → `find_one()`.

**Gevent/greenlet (arm64):** després de buildout, si hi ha segfault: `./scripts/fix-gevent-py27.sh` (recompila `greenlet==0.4.17` + `gevent==1.4.0`).

**Comandaments ratchet:**

```bash
./scripts/collect-harness-metrics.sh   # publica .harness/metrics.json
./scripts/harness-baseline.py capture  # fixa llindars (Fase 2, un cop)
./scripts/harness-baseline.py capture --tighten  # després de millorar mètriques
./scripts/harness-baseline.py check    # comprova no-regressió
./init-brownfield.sh                   # gate complet (governança + ratchet)
```

## 2. Bugs coneguts (oberts)

| id / ticket | Símptoma | Mòdul afectat | `type` previst |
|-------------|----------|---------------|----------------|
| BL-1 | ~~14 tests fallen (13+1) en suite completa post-coverage~~ | `src/max` (diversos) | `debt` — **corregido 2026-06-26** |
| BL-2 | `addComment` 500 si activitat sense `contexts` | `max/models/activity.py` | `fix` — corregit localment |

## 3. Quarantena (codi conegut, **no tocat encara**)

| Ruta | Motiu |
|------|-------|
| `src/bigmax` | Router multi-instància legacy; no s'utilitza |
| `src/max.ui.js` | Widget v4; substituït per max.ui5.js |
| `src/gummanager.libs` | Generador entorns antic; no funciona |
| `src/utalk-python-client` | Client Python STOMP; no s'utilitza |
| `src/rabbitmq_auth_backend_max` | Plugin auth OAuth Rabbit 3.3.5 — no portar a renovació |
| `src/rabbitmq-stomp` | Plugin STOMP custom legacy — no portar |

## 4. Deute estructural (observacions)

- **Runtime EOL:** Python 2.7 + Pyramid 1.5 + pymongo legacy — objectiu: renovació completa (decision doc).
- **Test runner restaurat** — primera execució completa: **727 tests**, 13 failures + 1 error + 20 skipped, **89% cobertura** (2026-06-25).
- **Gevent/greenlet (arm64):** recompilar amb `./scripts/fix-gevent-py27.sh` si segfault; pin `greenlet=0.4.17` (compatible gevent 1.4.0).
- **Tests d'integració:** `./bin/coverage` requereix MongoDB local (`./scripts/start-test-mongo.sh`).
- **SSL desactivat:** 39 ocurrències `verify=False` (Osiris checktoken, clients HTTP).
- **Osiris `/token-bypass`:** endpoint existent — ha d'estar firewalled (RN seguretat).
- **init.sh recursió infra:** corregit (package `infra` → `.` compartia gate arrel).
- **Multi-tenant 12 instàncies** sense tests d'integració automatitzats al CI.
- **Frontend legacy:** jQuery/Grunt (max.ui5.js), AngularJS 1.x (ulearnhub), Ionic (ushare).

## 5. Regles de domini (→ `specs/DOMAIN.md`)

RN-1..RN-17 **validades** per negoci (2026-06-25). Veure [`specs/DOMAIN.md`](./DOMAIN.md).

## 6. Historial baseline

| Data | Canvi |
|------|-------|
| 2026-06-25 | Captura inicial Fase 2 — ratchet actiu (4 mètriques; coverage pendent) |
| 2026-06-25 | Runner tests operatiu (`zope.exceptions = 4.6`); documentació comandes; coverage encara null |
| 2026-06-25 | Primera `./bin/coverage` completa: 89%, 727 tests; `coverage_min=89`; fix `activity.addComment` |
