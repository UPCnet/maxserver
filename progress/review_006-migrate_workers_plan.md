# Review — feature 6-migrate_workers_plan

**Veredicto:** APPROVED

## Precondiciones

| Agente | Archivo | Veredicto | Estado |
|--------|---------|-----------|--------|
| product-owner (code) | `progress/po_code_006-migrate_workers_plan.md` | APPROVED (post-fix) | OK |
| guard (code) | `progress/guard_code_006-migrate_workers_plan.md` | APPROVED (post-fix) | OK |
| accessibility (code) | — | N/A | Sin superficie UI (`package: workers`, `PROJECT.md` §5) |
| lead-designer (audit) | — | N/A | Sin mockups UI |

## Cobertura del spec

| RF | Estado | Evidencia |
|----|--------|-----------|
| RF-1 | [x] | `tasks/conversations.py`, `tasks/push.py`, `tasks/syncacl.py`, `redis_listener.py` — tests `test_conversations_task.py`, `test_push_task.py`, `test_syncacl_task.py`, `test_redis_listener.py`. Pipeline chat FCM: `persist_message` L82-93 → `publish_chat_notify` → `chat:*:notify` → `notify_chat`; test `test_persist_message_publishes_chat_notify` |
| RF-2 | [x] | `api_client.py`, `instances.py`, `get_tenant()` — `test_syncacl_task.py`, `test_tasks.py::test_tenant_registry` |
| RF-3 | [x] | `max_retries=3` + `countdown=2 ** self.request.retries` en `tasks/push.py`, `tasks/syncacl.py`, `tasks/conversations.py`; `test_notify_chat_skipped` (skip no-retry) |
| RF-4 | [x] | `push_service._filter_tokens` + `#pushdebug` — `test_filter_tokens_excludes_sender`, `test_filter_tokens_includes_sender_with_pushdebug` |
| RF-5 | [x] | `tasks/syncacl.py` + max-api `context_acl.py`, routers — `test_syncacl_task.py`, `test_workers_support.py` (5 tests) |
| RF-6 | [x] | `oauth_client.service_token()` prioriza `restricted_user_token` de ini — `test_oauth_client.py::test_service_token_uses_ini_token`, `test_service_token_fallback_bypass` |
| RF-7 | [x] | `config.resolved_firebase_path()` — `test_send_push_skips_without_firebase` |
| RF-8 | [x] DEFERIDO MVP | Sin `tasks/tweety` ni cola `twitter:*`. **Decisión humana documentada** (patrón features 4/5) en `impl_006`, `manual_006`, `po_code_006`. No bloquea cierre MVP local abacus |
| RF-9 | [x] | `logger.info` en `push_service.py` L256-261, `redis_listener.py` L41/L55/L63/L76 |
| RF-10 | [x] | `./init.sh` maxserver: exit 0 (ratchet verd) |

## Post-fix verificado (cierre hallazgos previos)

| ID | Hallazgo | Verificación |
|----|----------|--------------|
| PO-C1 | Pipeline chat FCM sin productor | `conversations.py:82-93` + `test_persist_message_publishes_chat_notify` |
| G-C1 | `service_token` ignoraba JWT ini | `oauth_client.py:26-31` + `test_service_token_uses_ini_token` |
| G-C3 | Device tokens en resultado Celery | `push_service.py:263-271` — solo `sent`/`failed`/`total` |
| G-C4 | Tenant mismatch Redis | `redis_listener.py:26-65` + `test_dispatch_rejects_tenant_mismatch`, `test_dispatch_syncacl_rejects_domain_mismatch` |
| R-3 (review previo) | Sin assert `publish_chat_notify` | `test_persist_message_publishes_chat_notify` L94-98 |

## Gate automático

```text
./init.sh (maxserver)                              → OK
pytest packages/max-workers/tests                  → 34 passed
pytest packages/max-api/tests/test_workers_support → 5 passed
```

## Checkpoints

- C0: [x] Spec `specs/migrate_workers/spec.md`; RF-1..RF-7/RF-9 cubiertos; RF-8 deferido MVP documentado; no se portó Rabbit como broker final
- C1: [x] Arnés completo; `./init.sh` verde
- C2: [x] Una feature `in_progress` (6); tests pasan
- C3: [x] Capas respetadas (max-workers → REST max-api; authZ en routers max-api)
- C4: [x] Tests unitarios por RF observable; manual smoke local M-1..M-4; PRE smoke §10 deferido ops (brownfield, patrón F4/F5)
- C5: [x] `impl_006` + `manual_006` en disco; gate ratchet verde

- P0 po_code: [x] APPROVED post-fix
- S0 guard_code: [x] APPROVED post-fix (G-C2/G-C5 deferidos PRE/ops, no bloquean MVP local)
- A0: N/A
- D0: N/A

## Deuda / ops documentada (no bloquea APPROVED)

1. **RF-8 maxtweety:** feature futura o actualizar acceptance en cierre harness si permanece fuera MVP.
2. **PO-C5 / spec §10:** smoke PRE FCM/syncacl en tenant pilot (`unite`/`abacus`) antes cutover PRO.
3. **G-C2:** hardening `token-bypass` username scope — debt max-auth/ops (heredado feature 5).
4. **G-C5:** tests HTTP 403 integración endpoints workers-support — debt PRE o feature `debt`.
5. **PO-C4:** diferenciar 404 subscribe (usuario vs contexto) en `process_acl` — recomendación no bloqueante.
6. **impl_006:** actualizar conteo tests (34, no 29) en próxima edición opcional.

## Aspectos correctos (destino)

- Pipeline chat FCM end-to-end: STOMP → `chat:*:in` → `persist_message` → REST → `publish_user_inbox` (ack) + `publish_chat_notify` (FCM) → `notify_chat` → `send_push` con RN-8.
- Push actividad: `activity:{tenant}:{hash}` → `notify_activity` (paridad maxbunny).
- syncacl: subscribe/unsubscribe/grant/revoke + `create_person` en 404; max-api `_require_service_or_manager`.
- RN-14/RF-6: JWT permanente de `instances.ini` como primera opción; bypass solo fallback.
- Aislamiento tenant Redis: `_tenant_matches` en los cuatro patrones de canal.
- Manual smoke local abacus documentado (M-1..M-4).

## Review

Re-auditoría final tras post-fix: precondiciones `po_code` y `guard_code` en APPROVED; hallazgos HIGH (PO-C1, G-C1, G-C3, G-C4) cerrados en código y tests; RF-8 maxtweety deferido MVP con trazabilidad explícita (mismo criterio que features 4 y 5). Gate ratchet y 39 pytest (34 + 5) verdes. **APPROVED** — listo para `product-owner` Modo D (`specs/DOMAIN.md`) y `./scripts/feature-close.sh 6-migrate_workers_plan`.
