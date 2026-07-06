# Plan de actualización MongoDB 5.0.32 → 8.x

> Feature 3 · [`specs/migrate_mongo/spec.md`](../specs/migrate_mongo/spec.md) §10  
> Estrategia acordada: **A — Greenfield restore**

## Resumen

| | Origen (PRO) | Destino |
|--|--------------|---------|
| Versión | MongoDB **5.0.32** Docker | **8.0.9+** (patch fijado en deploy) |
| Datos | 24 DBs compartidas | Mismo contenido vía `mongodump`/`mongorestore` |
| Blobs | `var/avatars` + `var/repository` | **rsync** (GridFS → feature 7) |

Referencia oficial: [MongoDB release notes](https://www.mongodb.com/es/docs/manual/release-notes/)

## Estrategia A (recomendada)

1. `mongodump` desde prod 5.0.32 (24 DBs)
2. Desplegar cluster **nuevo** Mongo 8.x (PRE, luego PRO)
3. `mongorestore --drop` en cluster 8.x
4. Smoke apps + `verify-counts.py`
5. `setFeatureCompatibilityVersion: "8.0"` solo si smoke OK
6. Cluster 5.0.32 queda como fallback hasta sign-off

**No requiere** upgrade in-place 5→6→7→8 en prod si el destino es cluster nuevo.

## Estrategia B (alternativa)

Rolling upgrade sobre replica set existente:

```
5.0.32 → 6.0.x → 7.0.x → 8.0.x
         FCV 6.0   FCV 7.0   FCV 8.0
```

Secondaries primero → step down primary → FCV por major. Ver [upgrade replica set](https://www.mongodb.com/docs/manual/release-notes/7.0-upgrade-replica-set/) (repetir patrón per major).

## Fases operativas

| Fase | Entorno | Acción | Gate |
|------|---------|--------|------|
| **U0** | Dev local | `max-platform` `mongo:8.0.9`; `local-u0-smoke.sh` | CI / compose healthy |
| **U1** | PRE | Cluster Mongo 8.x + auth | `upgrade-check.sh` |
| **U2** | PRE | Dump pilot → restore 8.x | `verify-counts.py` diff 0 |
| **U3** | PRE | Smoke legacy + max-platform | OAuth + contract tests |
| **U4** | PRE | 6 tenants §6.3; FCV 8.0 | Checklist dry-run |
| **U5–U7** | PRO | Dump final → restore → cutover → apagar 5.0.32 | Ops sign-off |

## Herramientas

| Herramienta | Versión |
|-------------|---------|
| MongoDB Database Tools | 100.x |
| `mongosh` | 2.x |
| PyMongo (stack moderno) | ≥ 4.10 |
| PyMongo legacy (PRE temporal) | 3.12.3 — validar a U3 |

## Scripts

```bash
# Restore arxiu infra (PRE o PRO)
./scripts/migrate-mongo/restore-archive.sh --archive PATH --instance abacus --docker
./scripts/migrate-mongo/restore-archive.sh --archive PATH --pre --docker    # 6 tenants
./scripts/migrate-mongo/restore-archive.sh --archive PATH --all --docker    # 12 tenants PRO

# Dump mateix format
./scripts/migrate-mongo/dump-all.sh --archive --backup-root ./var/backups

./scripts/migrate-mongo/list-archive.sh --archive PATH
./scripts/migrate-mongo/local-pilot.sh --archive PATH --instance abacus
./scripts/migrate-mongo/upgrade-check.sh HOST
./scripts/migrate-mongo/local-u0-smoke.sh   # U0 sense PRE
```

## Rollback

| Momento | Acción |
|---------|--------|
| Antes FCV 8.0 | Restore mongodump a cluster 5.0.32; revertir DNS |
| Después FCV 8.0 | Preferir restore desde backup; no downgrade binario a ciegas |

## JWT (RF-8)

Preservar `osiris.jwt.secret` per instància evita re-login massiu (RN-13..17). Decisión ops documentada a `customizeme.cfg` / cutover checklist.
