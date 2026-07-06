# Product-owner — spec feature 3 `migrate_mongo_plan`

- **Data:** 2026-06-29
- **Spec:** `specs/migrate_mongo/spec.md`
- **Verdict:** **APPROVED** (aprovació humana directa)

## Resum

| Decisió | Detall |
|---------|--------|
| Target MongoDB | **8.x** (greenfield restore des de 5.0.32) |
| Blobs filesystem | **rsync** a Fase C/D; GridFS → feature 7 `pending` |
| Alcance | 24 DBs + auth + indexes + rollback; sense Hub/workers |

## Coherència DOMAIN.md

- RN-1..17: ObjectIds i tokens OAuth preservats via mongodump/restore — OK
- Fitxers var/ fora Mongo documentats explícitament — OK

## Següent pas

Implementació ops (Fase C): scripts `scripts/migrate-mongo/*` quan s'executi feature 3 com a `in_progress`.
