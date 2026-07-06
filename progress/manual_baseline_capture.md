# Verificació manual — baseline_capture (feature 2)

## Checklist humà

- [x] Revisar `specs/BASELINE.md` — quarantena i deute estructural coherents amb `PROJECT.md`
- [x] `./init.sh` verd
- [x] `./init-brownfield.sh` verd (ratchet)
- [ ] (Opcional) Restaurar `bin/test` Py2.7 i afegir `coverage_min` al ratchet
- [ ] (Opcional) Substituir proxy `verify=False` per `pip-audit` real

## Comandes

```bash
./scripts/collect-harness-metrics.sh
./scripts/harness-baseline.py check
./init-brownfield.sh
```
