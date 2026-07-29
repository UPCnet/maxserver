# impl — Feature 13 `migrate_ops_logging`

**Repo implementación:** `max-platform`  
**Estado:** implementado (pendiente PO/guard/reviewer + `./init.sh`)

## Entregables

| Área | Cambio |
|------|--------|
| `packages/max-logging` | Paquete compartido: context, JSON formatter, middleware, Celery signals, redis envelope, exception reporter + **exception_mongo** |
| Nginx | `log-format-json.conf`: `json_main` stdout con `tenant`, `route_kind`, `request_id`; `X-Request-ID` en proxy |
| max-api / max-auth / hub-api / max-realtime | `configure_logging` + `RequestLoggingMiddleware`; exception handlers |
| max-workers | 5 `log_channel`; Celery retry/failure → `retries`; propagación `request_id` en tasks/httpx |
| hub-client | `X-Request-ID` en `HubClient` / `get_max_info` |
| hub-admin | `requestIdInterceptor` registrado en `app.config.ts` |
| **Excepciones Hub** | **MongoDB** `max_{tenant}.exceptions` + `hub.exceptions` (sin PVC) |
| Docs | `docs/ops-logging.md` |
| Smoke | `scripts/smoke-logging.sh` |

## Tests ejecutados (local)

- `packages/max-logging`: 3 passed
- `packages/max-workers`: 35 passed
- `packages/max-api`: 178 passed
- `packages/hub-api`: 37 passed

## Notas

- Excepciones: colección `exceptions` por tenant (`max_{instance}`) y hub (`hub` DB). `_id` = hash SHA1.
- `redis_listener` no re-enriquece payload (evita contaminación contextvars; `request_id` viene del publisher).

## Pendiente cierre harness

- [ ] product-owner (code) + guard (code)
- [ ] reviewer APPROVED
- [ ] product-owner Modo D → `specs/DOMAIN.md`
- [ ] `./init.sh` verde en maxserver
- [ ] `./scripts/feature-close.sh 13-migrate_ops_logging`
