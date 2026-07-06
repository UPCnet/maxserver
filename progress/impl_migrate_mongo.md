# Implementació — feature 3 `migrate_mongo_plan`

- **Data:** 2026-06-29 (actualitzat)
- **Estat:** `in_progress` (pausada) — U0 + pilot local abacus **DONE**; PRE/PRO **deferred al final** (decisió 2026-06-29)

## Entregat

### maxserver (`infra`)

| Fitxer | Descripció |
|--------|------------|
| `scripts/migrate-mongo/instances.sh` | 12 tenants + 6 PRE |
| `scripts/migrate-mongo/lib.sh` | Helpers + mongosh via docker |
| `scripts/migrate-mongo/dump-all.sh` | RF-1, `--archive`, `--dry-run` ✓ |
| `scripts/migrate-mongo/restore-staging.sh` | Restore carpetes per DB |
| `scripts/migrate-mongo/restore-archive.sh` | Restore des d'arxiu `--archive` únic |
| `scripts/migrate-mongo/list-archive.sh` | Llistar namespaces sense restaurar |
| `scripts/migrate-mongo/local-pilot.sh` | Orquestra pilot local (restore + verify + upgrade-check) |
| `scripts/migrate-mongo/copy-files.sh` | rsync avatars/repository |
| `scripts/migrate-mongo/verify-counts.py` | RF-2 comptes crítics |
| `scripts/migrate-mongo/upgrade-check.sh` | RF-11 versió + FCV |
| `scripts/migrate-mongo/local-u0-smoke.sh` | U0 sense PRE |
| `scripts/migrate-mongo/smoke-pilot-read.sh` | U3 parcial — lectura documents post-restore |
| `scripts/migrate-mongo/README.md` | Runbook |
| `docs/migrate-mongo-upgrade-plan.md` | §10 estrategia A |
| `docs/migrate-mongo-dryrun-checklist.md` | Checklist PRE/PRO |
| `docs/migrate-mongo-local-pilot.md` | Pilot local amb arxiu infra |
| `docs/migrate-mongo-consultas.pdf` | Guia mongosh (2 opcions + consultes) |

### max-platform (U0)

| Canvi | Detall |
|-------|--------|
| `docker-compose.yml` | `mongo:7` → **`mongo:8.0.9`** |
| `scripts/clone-all.sh` | CI_JOB_TOKEN HTTPS per GitLab CI |
| `.gitlab-ci.yml` | Health check workers abans contract tests |

## Verificació local

```text
./scripts/migrate-mongo/dump-all.sh --dry-run          → 24 DBs
./scripts/migrate-mongo/local-u0-smoke.sh              → 8.0.9 OK
./scripts/migrate-mongo/local-pilot.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 \
  --instance abacus                                    → OK
python3 scripts/migrate-mongo/verify-counts.py \
  --instance abacus --host 127.0.0.1 --port 27018      → counts OK
max-platform: pytest tests/contract/v3 -m "not golden" → 10 passed
./init.sh                                              → OK
```

### Pilot abacus — comptes (2026-06-29)

| Col·lecció | Documents |
|------------|-----------|
| users | 1056 |
| activity | 26391 |
| contexts | 13 |
| tokens (push) | 1604 |

Servidor: **8.0.9** · FCV: **7.0** (pendent 8.0 post-smoke)

## Pendent

### U3 local (següent)

- [x] Smoke lectura documents (`smoke-pilot-read.sh --instance abacus`) — 2026-06-29
- [ ] Smoke OAuth + GET activities/avatar contra mongo abacus restaurada
- [ ] `max.mongoindexes` local abacus
- [ ] FCV `8.0` post-smoke (`REQUIRE_FCV=1 upgrade-check.sh`)
- [ ] Contract/golden tests amb dades reals

### PRE / prod (blocked sense cluster PRE 8.x)

- [ ] U1: cluster PRE Mongo 8.x + auth
- [ ] U2: restore pilot PRE
- [ ] Escalat 6 tenants §6.3
- [ ] reviewer + po/guard code + `./init.sh` → `done`

## Notes

- Volum Docker mongo existent pot mostrar FCV `7.0` després upgrade imatge 7→8; executar `setFCV 8.0` només després smoke OK.
- `max-api` Fase A és skeleton (health + info); smoke RF-4/RF-6 requereix legacy buildout o implementació lectura Mongo (feature 5).
- GridFS explícitament **feature 7** — rsync es manté.
