# Pilot local — restore des d'arxiu `--archive` (PRE/PRO)

> Format estàndard infra: **un sol fitxer** `mongodbmax-{pre|pro}-YYYYMMDD`
> amb **totes** les DBs del cluster. Es filtra per tenant al restore.

## Fitxer rebut (exemple)

```
~/Downloads/mongodbmax-pre-20260629    # ~400+ MB, mongodump --archive
```

Conté totes les DBs PRE; per provar **abacus** només cal filtrar `max_abacus.*` + `osiris_abacus.*`.

## Flux ràpid — abacus

```bash
# 1. Mongo 8 local
cd ~/Development/Plone/max-platform && docker compose up -d mongo

# 2. Restore abacus des de l'arxiu
cd ~/Development/Plone/maxserver
./scripts/migrate-mongo/local-pilot.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 \
  --instance abacus
```

Equivalent explícit:

```bash
./scripts/migrate-mongo/restore-archive.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 \
  --instance abacus \
  --docker
```

## Tots els tenants PRE (6 instàncies, 12 DBs)

Quan el codi ho permeti:

```bash
./scripts/migrate-mongo/restore-archive.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 \
  --pre \
  --docker
```

Tenants: `abacus`, `enginyersbcn`, `miranza`, `provital`, `xaradpd`, `unite`.

## Cutover PRO (12 instàncies, 24 DBs)

Mateix procediment amb l'arxiu prod:

```bash
./scripts/migrate-mongo/restore-archive.sh \
  --archive /backup/mongodbmax-pro-YYYYMMDD \
  --all \
  --docker
```

## Inspecció de l'arxiu (sense restaurar)

```bash
./scripts/migrate-mongo/list-archive.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629
```

## Comptes després del restore

```bash
python3 scripts/migrate-mongo/verify-counts.py \
  --instance abacus --host 127.0.0.1 --port 27018
```

## Què demanar a infra (plantilla)

**PRE (proves locals / dry-run):**

> `mongodump --archive=/backup/mongodbmax-pre-YYYYMMDD` des de `mongodbmaxpre.upc.edu`
> (tot el cluster; sense gzip si és possible, mateix format que l'últim enviament).

**PRO (cutover final):**

> `mongodump --archive=/backup/mongodbmax-pro-YYYYMMDD` des de `mongodbmax.upc.edu`
> Finestra read-only breu; conservar ≥7 dies.

Generació des del nostre costat (si teniu credencials):

```bash
# PRE complet
export MONGO_HOST=mongodbmaxpre.upc.edu MONGO_USER=... MONGO_PASS=...
./scripts/migrate-mongo/dump-all.sh --archive --backup-root ./var/backups

# PRO complet (cutover)
export MONGO_HOST=mongodbmax.upc.edu
./scripts/migrate-mongo/dump-all.sh --archive --backup-root ./var/backups
```

## Format archive vs carpetes

| Format | Script restore |
|--------|----------------|
| **Arxiu únic** `--archive` (infra) | `restore-archive.sh` |
| Carpetes `max_*/` per DB (legacy) | `restore-staging.sh` |

## Origen vs destí

```
mongodbmaxpre / mongodbmax  →  mongodump --archive  →  fitxer únic
                                    │
                                    ▼
              restore-archive.sh --instance|--pre|--all
                                    │
                                    ▼
              Docker mongo:8.0.9 :27018  (local) o cluster 8.x (PRE/PRO)
```

## Rollback local

```bash
cd max-platform && docker compose down -v
```
