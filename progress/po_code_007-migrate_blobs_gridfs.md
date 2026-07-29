# Product Owner (code) — feature 7 `migrate_blobs_gridfs`

**Veredicto:** APPROVED

## Resumen

La implementación en `max-platform` cumple el MVP local acordado: ingest `data/{tenant}-var/` → GridFS, `max-api` sirve avatars PNG y adjuntos desde GridFS, uploads nuevos van a GridFS (sin `max_files`), smoke widget abacus + enginyersbcn validado en sesión humana.

## Trazabilidad RF

| RF | Estado | Evidencia |
|----|--------|-----------|
| RF-1, RF-1a | OK | `people.py` GET PNG + `AVATAR_GET_REQUIRES_AUTH`; tests `test_avatar_reads.py` |
| RF-2 | OK | `/avatar/large`, `/avatar/mini`; thumbs legacy |
| RF-3 | OK | `ingest-blobs-to-gridfs.py` indexa `people/` + `missing-*.png` |
| RF-4, RF-5 | OK | `gridfs_storage.py` lectura + thumb generado; fallback `BLOBS_SOURCE_DIR` |
| RF-6, RF-7 | OK | `--dry-run`, idempotencia MD5 skip |
| RF-8 | OK | Verificación manual conteos GridFS post-ingest (abacus + enginyersbcn) |
| RF-9 | OK | Widget `chat-widget-test-local.html` avatars reales; check verde tras sync token |
| RF-10 | OK | POST multipart avatar → GridFS |
| RF-11, RF-12 | OK | `message_uploads.py`, `activity_uploads.py`; compose sin `max_files` |

## Fuera de alcance (correcto)

- `copy-files.sh` rsync: **no eliminado** (sign-off ops posterior, spec §2 NO entra)
- Avatar conversa: spec defería MVP; **implementado** como extra (`conversations.py` GET/HEAD avatar) — no bloquea cierre
- Cutover PRE/PRO: feature 3 `blocked`

## RN Modo D (pendiente post-close)

Proponer RN-27..RN-29 en `specs/DOMAIN.md` (ver `po_spec_migrate_blobs_gridfs.md`).
