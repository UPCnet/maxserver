# Review — feature 7 `migrate_blobs_gridfs`

**Veredicto:** APPROVED

## Precondiciones

| Agente | Archivo | Veredicto |
|--------|---------|-----------|
| product-owner (spec) | `progress/po_spec_migrate_blobs_gridfs.md` | APPROVED |
| guard (spec) | `progress/guard_spec_migrate_blobs_gridfs.md` | APPROVED |
| product-owner (code) | `progress/po_code_007-migrate_blobs_gridfs.md` | APPROVED |
| guard (code) | `progress/guard_code_007-migrate_blobs_gridfs.md` | APPROVED |
| accessibility (code) | — | N/A (API blobs; widget legacy sin cambios de a11y en esta feature) |

## Cobertura acceptance (`feature_list.json`)

| Criterio | Estado |
|----------|--------|
| Script ingest dry-run + MD5 | OK |
| max-api GET avatar/adjunts GridFS | OK |
| Contador GridFS ≈ ficheros disco pilot | OK (abacus; enginyersbcn replicado en doc ops) |
| Eliminar rsync `copy-files.sh` | **Defer** ops (spec explícito) |

## Gate automático

```text
./init.sh (maxserver)                    → OK
pytest packages/max-api/tests (max-platform) → 95 passed
```

## Smoke manual (humano sesión 2026-07-10)

| ID | Verificación | OK |
|----|--------------|-----|
| G-1 | Ingest dry-run | ✓ |
| G-2 | Ingest real contadores | ✓ |
| G-3 | GET avatar PNG | ✓ |
| G-4 | avatar/large, /mini | ✓ |
| G-5 | Widget avatars reales | ✓ |
| G-6 | Upload chat post-ingest | ✓ |
| G-7 | compose sin `max_files` | ✓ |
| G-8 | Re-ingest skipped | ✓ |

Extras validados: restore Mongo multi-tenant, sync `restricted_user_token`, endpoint `GET /conversations/{id}/avatar`, nginx `/{instance}/dev/` para widget multi-tenant.

## Deuda / siguientes (no bloquean cierre MVP local)

- G-S1: avatar público sin enumeración usuarios (404 vs missing-people)
- PRE cutover Mongo + GridFS ingest ops (feature 3 `blocked`)
- PO Modo D: actualizar `DOMAIN.md` RN-27..29
- Commit git `max-platform` + harness `maxserver` (decisión humana)

## Cierre

Cierre formal **sin commit git** (igual que feature 8), por petición humana 2026-07-10.
