# Implementació — baseline_capture (feature 2)

**Data:** 2026-06-25 · **Estat:** completat

## Entregables

| Acceptance | Estat |
|------------|-------|
| `specs/BASELINE.md` complet | ✅ |
| `.harness/metrics.json` publicat | ✅ via `scripts/collect-harness-metrics.sh` |
| `.harness/baseline.json` estat ratchet | ✅ `harness-baseline.py capture` @ 7f4b846 |
| `./init.sh` verd | ✅ (+ fix recursió infra package) |

## Canvis

- **`init.sh`:** skip package `infra` (`.`) per evitar recursió infinita.
- **`scripts/collect-harness-metrics.sh`:** nou script de mètriques estàtiques brownfield.
- **`specs/BASELINE.md`:** fotografia de deute completada.
- **`.harness/metrics.json`** + **`.harness/baseline.json`:** llindars capturats.

## Mètriques capturades

```json
{
  "coverage": null,
  "lint_warnings": 222,
  "lint_errors": 0,
  "security_high": 39,
  "a11y_serious": 0
}
```

## Notes

- **Coverage null:** `bin/test` / `bin/coverage` fallen per incompatibilitat Py2.7 + zope.exceptions en arm64. Cal restaurar runner o mesurar en CI legacy abans d'estrenyer `coverage_min`.
- **Seguretat proxy:** compte `verify=False`; substituir per `pip-audit` quan CI ho permeti.
- Gate brownfield: `./init-brownfield.sh` verd.

## Següent pas

Feature 3 — `migrate_mongo_plan`: «genera el spec de la feature 3»
