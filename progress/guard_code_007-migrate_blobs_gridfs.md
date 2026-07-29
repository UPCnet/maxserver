# Guard (code) — feature 7 `migrate_blobs_gridfs`

**Veredicto:** APPROVED

## Resumen

GridFS aislado por `max_{instance}`; ingest idempotente por clave+MD5; sin secretos en respuestas API. Hallazgos MEDIUM del spec (G-S1 enumeración usuarios en avatar, G-S4 límites tamaño) quedan como **deuda documentada** — no bloquean MVP local.

## Checklist

| ID | Severidad | Estado | Nota |
|----|-----------|--------|------|
| G-S1 | MEDIUM | Deuda | GET avatar puede 404 si user no existe (vs legacy 200 missing) — fix futuro |
| G-S2 | MEDIUM | OK | Claves GridFS por plantilla fija, no path traversal |
| G-S3 | MEDIUM | OK | Re-ingest sobrescribe si MD5 distinto (`_put_file` delete+put) |
| G-S4 | MEDIUM | Deuda | Sin límite tamaño ingest/API en MVP local |
| G-S5 | LOW | OK | Errores API genéricos |
| G-S6 | LOW | Info | ACL adjuntos activitat — paridad OAuth, ACL contexto deuda separada |

## Evidencia

- `./init.sh` maxserver → OK (ratchet)
- `pytest packages/max-api/tests` → 95 passed
- Token servicio: sync `restricted_user_token` documentado en manual (401 evitado)
