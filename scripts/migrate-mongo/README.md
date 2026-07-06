# Migración MongoDB MAX — runbook ops

Scripts per **feature 3** (`specs/migrate_mongo/spec.md`). Target: MongoDB **8.x**.

## Format backup estàndard (infra)

**Un sol fitxer** per cluster — el que rep envia PRE/PRO:

| Entorn | Host origen | Nom fitxer |
|--------|-------------|------------|
| PRE | `mongodbmaxpre.upc.edu` | `mongodbmax-pre-YYYYMMDD` |
| PRO | `mongodbmax.upc.edu` | `mongodbmax-pro-YYYYMMDD` |

Generat amb `mongodump --archive=...` (totes les DBs). Restore amb **`restore-archive.sh`**.

## Requisits

- Docker (local) o MongoDB Database Tools 100.x
- Python 3 + `pymongo>=4.10` per `verify-counts.py`
- rsync per `copy-files.sh` (avatars/repository, opcional)

## Restore des d'arxiu (recomanat)

```bash
# Pilot local — un tenant
./scripts/migrate-mongo/restore-archive.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 \
  --instance abacus \
  --docker

# 6 tenants PRE
./scripts/migrate-mongo/restore-archive.sh \
  --archive /backup/mongodbmax-pre-YYYYMMDD --pre --docker

# 12 tenants PRO (cutover)
./scripts/migrate-mongo/restore-archive.sh \
  --archive /backup/mongodbmax-pro-YYYYMMDD --all --docker
```

Wrapper pilot local: `local-pilot.sh --archive PATH --instance abacus`

Llistar contingut: `list-archive.sh --archive PATH`

## Dump (generació del mateix format)

```bash
# PRE complet → mongodbmax-pre-YYYYMMDD
export MONGO_HOST=mongodbmaxpre.upc.edu MONGO_USER=... MONGO_PASS=...
./scripts/migrate-mongo/dump-all.sh --archive --backup-root ./var/backups

# PRO complet (cutover)
export MONGO_HOST=mongodbmax.upc.edu
./scripts/migrate-mongo/dump-all.sh --archive --backup-root ./var/backups
```

## Restore per carpetes (legacy)

Si el dump ve per DB en carpetes separades: `restore-staging.sh --backup-root DIR`

## Scripts

| Script | Ús |
|--------|-----|
| `restore-archive.sh` | **Arxiu únic** PRE/PRO → Mongo 8 |
| `list-archive.sh` | Inspecció arxiu sense restore |
| `dump-all.sh` | Dump amb `--archive` o per carpetes |
| `local-pilot.sh` | Pilot portàtil (archive + verify) |
| `restore-staging.sh` | Restore carpetes per DB |
| `verify-counts.py` | Comptes post-restore |
| `smoke-pilot-read.sh` | Smoke lectura documents (U3 parcial) |
| `upgrade-check.sh` | Versió + FCV |
| `copy-files.sh` | rsync var/avatars + repository |

## Referències

- [`docs/migrate-mongo-local-pilot.md`](../../docs/migrate-mongo-local-pilot.md)
- [`docs/migrate-mongo-upgrade-plan.md`](../../docs/migrate-mongo-upgrade-plan.md)
- [`docs/migrate-mongo-dryrun-checklist.md`](../../docs/migrate-mongo-dryrun-checklist.md)
