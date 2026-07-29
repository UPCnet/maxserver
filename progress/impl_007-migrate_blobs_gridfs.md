# Implementación — feature 7 `migrate_blobs_gridfs`

**Repo:** `max-platform` (max-api, scripts, docker-compose)  
**Estado:** `done` — review APPROVED 2026-07-10 (cierre sin commit git)  
**Versión max-api:** 0.5.0

## Resumen

Migración de blob storage a **GridFS** en `max_{instance}`:

- Buckets `avatars` y `attachments`
- Lectura/escritura en `max-api` vía `gridfs_storage.py`
- Eliminado volumen `max_files` y `FILE_REPOSITORY` del stack local
- Script de ingest `scripts/ingest-blobs-to-gridfs.py`
- Avatars PNG (GET público MVP, POST OAuth), adjuntos chat/postbox en GridFS

## Archivos tocados

### Nuevo

| Archivo | Descripción |
|---------|-------------|
| `packages/max-api/src/max_api/gridfs_storage.py` | GridFS read/write avatars + attachments; fallback `BLOBS_SOURCE_DIR` |
| `scripts/ingest-blobs-to-gridfs.py` | Ingest `data/abacus-var/{avatars,repository}` → GridFS |
| `packages/max-api/tests/test_gridfs_storage.py` | Unit tests GridFS + fallback disco |
| `packages/max-api/tests/test_avatar_reads.py` | GET/POST avatar PNG |

### Modificado

| Archivo | Cambio |
|---------|--------|
| `file_storage.py` | Delega a GridFS; firma `store_activity_file(instance, ...)` |
| `config.py` | `blobs_source_dir`, `avatar_get_requires_auth`; sin `file_repository` |
| `auth.py` | `optional_oauth()` para GET avatar |
| `routers/people.py` | GET avatar PNG, `/avatar/{size}`, POST multipart |
| `routers/messages.py`, `routers/activities.py` | `read_activity_blob(instance, ...)` |
| `message_uploads.py`, `activity_uploads.py` | Escritura GridFS con `instance` |
| `docker-compose.yml` | Monta `./data/abacus-var:ro`; sin `max_files` |
| `.env.example`, `.env.ci-*`, `.gitlab-ci.yml` | `BLOBS_SOURCE_DIR`, `AVATAR_GET_REQUIRES_AUTH` |
| `tests/conftest.py` | `enable_gridfs_integration()` mongomock |
| Tests existentes | Adaptados a GridFS |

## Tests

```bash
cd max-platform/packages/max-api
python -m pytest tests/ -q
# 95 passed (2026-07-10)
```

## Config

| Variable | Default local | Uso |
|----------|---------------|-----|
| `BLOBS_SOURCE_DIR` | `/data/abacus-var` | Fallback disco pre-ingest |
| `AVATAR_GET_REQUIRES_AUTH` | `false` | GET avatar público MVP |

## Pendiente (humano)

_Ninguno para cierre MVP local._

## Post-cierre

1. Commit `max-platform` + harness `maxserver` (opcional, pendiente decisión humana)
2. PO Modo D → `DOMAIN.md` RN-27..29
3. PRE cutover (feature 3)
