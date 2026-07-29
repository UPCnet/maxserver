# Product Owner (code) — feature 6

**Veredicto:** APPROVED

## Resumen

Re-auditoría tras post-fix: el **pipeline FCM de chat** queda cerrado (`persist_message` → `publish_chat_notify` → `chat:{tenant}:{convId}:notify` → `notify_chat`), **RN-14/RF-6** usa `restricted_user_token` de `instances.ini` como primera opción, y el listener Redis aplica `_tenant_matches` en todos los patrones. **RF-8 maxtweety** queda **deferido MVP** con el mismo patrón de decisión humana que features 4 y 5 (documentado en `impl_006`, `manual_006`). Cobertura de dominio suficiente para cierre MVP local abacus de conversations + push + syncacl.

## Cobertura RN / RF

| RN o RF | Implementación | Estado |
|---------|----------------|--------|
| RN-8 (push FCM) | `push_service.py` + `persist_message` → `publish_chat_notify` + `notify_activity`/`notify_chat` | **OK** — actividad y chat |
| RN-10 (syncacl) | `tasks/syncacl.py` + `context_acl.py` + routers contexts/people | OK |
| RN-14 (token servicio no revocable) | `service_token()` → `restricted_user_token` ini; fallback `token-bypass`; max-auth bloquea revoke | OK |
| RN-15 (`restricted_user` por instancia) | `instances.py` + `MaxApiClient._headers` + fixture `medichem` → `srv_ushare` | OK |
| RF-1 (tasques conversations, push, syncacl) | `persist_message` + `publish_chat_notify`; listener 4 patrones | OK |
| RF-2 (multi-tenant) | `get_tenant` + `MaxApiClient(tenant)` + `_tenant_matches` | OK |
| RF-3 (reintentos) | `max_retries=3`, backoff exponencial | OK |
| RF-4 (push sender + pushdebug) | `_filter_tokens` + tests | OK |
| RF-5 (syncacl subscribe/unsubscribe/grant/revoke) | `process_acl` + REST ACL | OK |
| RF-6 (instances.ini) | Parser + `service_token` consume token; 4 tenants test | OK (12 prod = despliegue) |
| RF-7 (Firebase cloudapis.ini) | `config.resolved_firebase_path()` | OK |
| RF-8 (maxtweety) | No implementado | **DEFERIDO MVP** (decisión humana; patrón F4/F5) |
| RF-9 (logging) | `logger.info` en push/listener | OK |

## Trazabilidad RF → RN (código)

| RF | RN / regla | Evidencia | Estado |
|----|------------|-----------|--------|
| RF-1 | RN-7, RN-8 | `conversations.py` L82-93 `publish_chat_notify`; `notify.py` L34-47; `redis_listener.py` L48-49 | OK |
| RF-4 | RN-8 | `push_service._filter_tokens`; resultados sin tokens (L247-271) | OK |
| RF-5 | RN-10 | `tasks/syncacl.py`, `context_acl.py` | OK |
| RF-2 | RN-14, RN-15 | `oauth_client.service_token` L29-30; `api_client._headers` | OK |
| RF-6 | RN-14, RN-15 | `instances.py` + `test_oauth_client.py` | OK |
| RF-8 | — | `impl_006`, `manual_006` §Notas ops | DEFERIDO |

## Hallazgos (re-auditoría)

| ID | Severidad | Hallazgo | Archivo | Estado |
|----|-----------|----------|---------|--------|
| PO-C1 | HIGH | Pipeline chat FCM sin productor `chat:*:notify` | `conversations.py`, `notify.py` | **CERRADO** — `publish_chat_notify` tras POST; test `test_persist_message_publishes_chat_notify` |
| PO-C2 | MEDIUM | RF-8 maxtweety ausente vs acceptance §12 | — | **ACEPTADO** — defer MVP explícito (patrón feature 4 RF-8 / feature 5 PRE); Modo D documentará gap |
| PO-C3 | LOW | `restricted_user_token` obligatorio pero no usado | `oauth_client.py` L29-30 | **CERRADO** — prefer ini; `test_service_token_uses_ini_token` |
| PO-C4 | LOW | `process_acl` 404 en subscribe asume usuario ausente (contexto inexistente → `create_person` innecesario) | `tasks/syncacl.py` L39-47 | **ABIERTO** — recomendado; no bloquea MVP local (paridad legacy aproximada) |
| PO-C5 | INFO | Smoke PRE FCM/syncacl (spec §10) pendiente ops | `manual_006` | **DEFERIDO** — checklist PRE antes cutover PRO |
| PO-C6 | INFO | Fallback `token-bypass` requiere IPs autorizadas nginx | `oauth_client.py`, `manual_006` | **DOCUMENTADO** — ops PRE |

### Fixes verificados (post-fix)

| Fix ref | Verificación |
|---------|--------------|
| PO-C1 | `publish_chat_notify(tenant, conv_id, routing_key=f"{conv_id}.notifications", body={...})` en `persist_message` L82-93; canal `chat:{tenant}:{convId}:notify` en `notify.py` L34-47 |
| G-C1 | `service_token`: `if cfg.restricted_user_token: return cfg.restricted_user_token` antes de bypass |
| G-C3 | `send_push` retorna `sent`/`failed`/`total` sin device tokens en resultado Celery |
| G-C4 | `_tenant_matches` en `chat:*:in`, `chat:*:notify`, `activity:*`, `syncacl:*`; tests `test_dispatch_rejects_tenant_mismatch`, `test_dispatch_syncacl_rejects_domain_mismatch` |
| RF-8 | `manual_006` L62, `impl_006` §Desviaciones — maxtweety fuera alcance MVP |

## Aspectos correctos (dominio)

- **Chat FCM end-to-end:** STOMP → `chat:*:in` → `persist_message` → REST → `publish_user_inbox` (STOMP ack) + `publish_chat_notify` (FCM) → `notify_chat` → `get_conversation_tokens` + RN-8 filtros.
- **Push actividad:** `activity:{tenant}:{hash}` → `notify_activity` → `get_context_tokens` respeta `unsubscribedToPush` (RN-3).
- **RN-8 filtros:** exclusión remitente salvo `#pushdebug`; tests `test_filter_tokens_*`.
- **syncacl:** orden subscribe → unsubscribe → revoke → grant; hash SHA1 contexto; creación persona si subscribe 404.
- **RN-15:** cabeceras OAuth `restricted_user` por tenant; endpoints tokens/ACL restringidos a service/Manager en max-api.
- **RN-7 path worker:** `POST /people/{sender}/conversations/{id}/messages` con usuario de servicio — coherente RN-26 vía max-api.
- **Wire format:** `maxcarrot.prepare_push_payload` normaliza body publicado en `publish_chat_notify`; `pack_message_ack` para ack STOMP.

## Tests automáticos (evidencia)

```text
packages/max-workers/tests — 31 passed (incl. test_persist_message_publishes_chat_notify, test_oauth_client, test_redis_listener tenant mismatch)
packages/max-api/tests/test_workers_support.py — 5 passed
```

## Cambios requeridos

*(Ninguno bloqueante para MVP local abacus.)*

Recomendaciones no bloqueantes para PRE/PRO:

1. **PO-C4:** Diferenciar 404 subscribe (usuario vs contexto) antes de `create_person`.
2. **PO-C5:** Ejecutar smoke §10 en tenant pilot PRE (`unite` / `abacus`).
3. **RF-8:** Feature futura o actualizar acceptance en cierre harness si maxtweety permanece fuera MVP.

## Preguntas al humano

*(Resueltas para cierre MVP local.)*

1. ~~¿Cerrar sin maxtweety?~~ → **Sí**, deferido MVP (patrón F4/F5).
2. ~~¿Productor `chat:*:notify` en worker o max-api?~~ → **En `persist_message` (max-workers)** — implementado.
