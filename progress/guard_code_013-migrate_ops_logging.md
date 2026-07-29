# Guard (code) — feature 13 `migrate_ops_logging`

**Veredicto:** APPROVED

## Resumen

Auditoría Modo B: logging JSON stdout sin ficheros sensibles en logs (Authorization, body `/token`, passwords — spec §9). `request_id` + `oauth_username` en ES requiere restricción índice (ops). Stack traces en una línea JSON. **`./init.sh` verde**. Tests: max-logging 3, max-workers 35, max-api 178, hub-api 37 passed.

## Hallazgos

| ID | Severidad | OWASP/CWE | Hallazgo | Recomendación |
|----|-----------|-----------|----------|---------------|
| G-C1 | INFO | A09 | Logs incluyen `oauth_username` en nginx JSON — paridad legacy; acceso ES restringido a ops/support | Documentado `docs/ops-logging.md`; RBAC índice corporativo (SO) |
| G-C2 | INFO | A09 | Tracebacks en campo `error` JSON — no multiline raw | Alineado spec §9; verificar collector SO parsea OK |
| G-C3 | LOW | A01 | `request_id` predecible si cliente envía valor fijo — no es secret | Aceptable; nginx genera UUID si falta header |
| G-C4 | INFO | A04 | Excepciones Mongo almacenan `raw_request` — puede contener query params | Paridad legacy Hub admin; acceso Mongo restringido Manager |

## Cobertura vs guard_spec (spec §9)

| Garantía | Estado |
|----------|--------|
| No loguear Authorization / passwords / body token | [x] Revisado middleware + nginx |
| `request_id` acceso restringido ES | [x] Documentado ops |
| Stack trace una línea JSON | [x] `json_formatter.py` |

## Checklist OWASP (logging)

- [x] **A01** — `request_id` no sustituye auth
- [x] **A02** — Sin JWT/tokens en logs por defecto
- [x] **A09** — Logging estructurado; PII mínima (username paridad legacy)
- [x] **A10** — Excepciones persistidas con control acceso Mongo

## Verificación automática

```
cd maxserver && ./init.sh → exit 0 (OK)
max-logging: 3 passed | max-workers: 35 | max-api: 178 | hub-api: 37
```

## Cambios requeridos

Ninguno — APPROVED.
