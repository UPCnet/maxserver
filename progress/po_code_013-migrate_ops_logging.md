# Product Owner (code) — feature 13 `migrate_ops_logging`

**Veredicto:** APPROVED

## Resumen

Implementación en `max-platform`: paquete `max-logging`, JSON stdout en nginx + servicios Python, propagación `request_id` HTTP/Redis/Celery/httpx, cinco `log_channel` en max-workers (paridad legacy), excepciones Hub en MongoDB con `request_id`, hub-client/hub-admin propagan `X-Request-ID`, docs `docs/ops-logging.md` y smoke `scripts/smoke-logging.sh`. Alineado con spec `specs/migrate_ops_logging/spec.md` RF-1..RF-13. Smoke PRE/Kibana deferido ops (patrón features 4–12).

## Veredicto por RF

| RF | Descripción | Veredicto | Evidencia |
|----|-------------|-----------|-----------|
| **RF-1** | Nginx JSON stdout `tenant`, `route_kind`, `request_id` | **PASS** | `deploy/nginx/snippets/log-format-json.conf` |
| **RF-2** | Nginx propaga `X-Request-ID` upstream | **PASS** | `deploy/nginx/snippets/proxy-common.conf` |
| **RF-3** | Paquete `max-logging` compartido | **PASS** | `packages/max-logging/src/max_logging/` |
| **RF-4** | Toda línea log app incluye `request_id` | **PASS** | `json_formatter.py`, `middleware.py`, `configure_logging` en servicios |
| **RF-5** | Redis/Celery payload incluye `request_id` | **PASS** | `redis_envelope.py`, `celery_signals.py`, max-api publish |
| **RF-6** | Cinco `log_channel` workers | **PASS** | max-workers `logging_config`: max-workers, retries, conversations, push, syncacl |
| **RF-7** | Retries Celery → `log_channel:retries` | **PASS** | `celery_signals.py` |
| **RF-8** | max-workers httpx → max-api reenvía header | **PASS** | httpx client en tasks |
| **RF-9** | hub-client + hub-admin propagan header | **PASS** | `hub-client/client.py`, `hub-admin` `requestIdInterceptor` |
| **RF-10** | Sin volúmenes log; excepciones Mongo | **PASS** | compose sin log volumes; `exception_mongo.py` |
| **RF-11** | Writer excepciones incluye `request_id` | **PASS** | `exception_reporter.py` |
| **RF-12** | `docs/ops-logging.md` | **PASS** | `max-platform/docs/ops-logging.md` |
| **RF-13** | `./init.sh` verde + smoke-logging.sh | **PASS** | init.sh exit 0; smoke script presente |

## Cobertura criterios de aceptación (§7 spec)

| Criterio | Estado |
|----------|--------|
| JSON stdout nginx + apps con `request_id` | OK |
| Propagación Redis/Celery/httpx | OK (tests unitarios; smoke E2E chat opcional defer) |
| Workers 5 `log_channel` paridad §3.1 | OK |
| hub-client + hub-admin header | OK |
| Excepciones Hub Mongo + request_id | OK |
| `docs/ops-logging.md` query traza | OK |
| `./init.sh` verde | OK |

## Hallazgos (residuals, no bloqueantes)

| ID | Severidad | Hallazgo | Recomendación |
|----|-----------|----------|---------------|
| PO-C1 | INFO | Smoke PRE Kibana no ejecutado — patrón defer ops | `manual_013` § Kibana PRE/PRO abans cutover |
| PO-C2 | INFO | Campo ES corporativo (`request_id` vs alias) pendiente SO | Spec §10 pregunta abierta — no bloquea MVP |
| PO-C3 | INFO | WS larga duración: `request_id` por sesión handshake (MVP spec §10) | Aceptado; sub-eventos heredan context |

## Cambios requeridos

Ninguno — cierre sin commit (sign-off usuario 2026-07-29).

## RN / DOMAIN — propuesta Modo D

| Acción | Detall |
|--------|--------|
| Añadir RN-32..RN-34 | Correlación `request_id`, `log_channel` workers, excepciones Hub Mongo |
| §7.0.7 | Feature 13 tancada MVP local — smoke PRE logging deferit ops |
| Glossari | `request_id`, `log_channel`, Hub Exceptions Mongo |
