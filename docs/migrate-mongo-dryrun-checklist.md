# Checklist dry-run Mongo PRE

> Feature 3 · Completar quan existisca cluster PRE Mongo 8.x  
> Fins llavors: validar **U0 + pilot local** amb `max-platform` + dades PRE abacus

## U0 local

- [x] `max-platform/docker-compose.yml` → `mongo:8.0.9`
- [x] `local-u0-smoke.sh` + contract tests mongo buit
- [x] **Pilot local tenant abacus** — dump PRE `mongodbmaxpre` → restore Docker local — [`migrate-mongo-local-pilot.md`](migrate-mongo-local-pilot.md)
- [ ] Smoke OAuth + activities contra dades restaurades (U3)
- [ ] FCV `8.0` local (post-smoke)

### Registre pilot local abacus

| Camp | Valor |
|------|-------|
| Data | 2026-06-29 |
| Arxiu | `mongodbmax-pre-20260629` |
| Tenant | abacus |
| users | 1056 |
| activity | 26391 |
| contexts | 13 |
| tokens (push) | 1604 |
| Versió Mongo | 8.0.9 |
| FCV | 7.0 (pendent 8.0) |
| Incidències | cap |

## PRE — provisionat (més endavant, quan el codi ho permeti)

- [ ] Cluster Mongo **8.x** PRE + auth (`mongoauth.cfg`)
- [ ] Host PRE documentat (substitueix `mongodbmaxpre.upc.edu` quan estigui llest)

## Pilot tenant (unite o abacus)

| Pas | Comanda / verificació | Data | Notes |
|-----|----------------------|------|-------|
| Arxiu rebut | `mongodbmax-pre-YYYYMMDD` (format `--archive`) | 2026-06-29 | PRE abacus |
| Llistar DBs | `list-archive.sh --archive PATH` | | |
| Restore pilot | `restore-archive.sh --archive PATH --instance abacus --docker` | 2026-06-29 | local OK |
| Comptes | `verify-counts.py --instance abacus` | 2026-06-29 | OK |
| Indexes | `./bin/max.mongoindexes -c config/max.ini` | | |
| Rsync files | `copy-files.sh --instance abacus` | | |
| Smoke OAuth | token + GET activities | | U3 pendent |
| Avatar | GET `/people/{user}/avatar` 200 | | |
| Platform | contract tests contra PRE | | |
| FCV 8.0 | només si smoke OK | | |
| upgrade-check | `REQUIRE_FCV=1 upgrade-check.sh` | | |

## Escalat 6 tenants PRE (§6.3)

`abacus`, `enginyersbcn`, `miranza`, `provital`, `xaradpd`, `unite`

- [ ] Restore 12 DBs (6 × 2)
- [ ] Smoke per tenant o mostreig
- [ ] Temps total restore documentat
- [ ] Aprovació ops abans PRO

## PRO cutover (Fase D)

- [ ] Dump final 24 DBs (finestra read-only breu)
- [ ] Backup ≥7 dies
- [ ] Restore cluster PRO 8.x
- [ ] Cutover DNS / nginx
- [ ] Smoke 12 instàncies
- [ ] Apagar cluster 5.0.32 post-observació

## Registre execució PRE/PRO

_Emplenar ops en executar PRE/PRO:_

| Camp | Valor |
|------|-------|
| Data dry-run PRE | |
| Tenant pilot | |
| Mida dump (GB) | |
| Temps restore | |
| Incidències | |
