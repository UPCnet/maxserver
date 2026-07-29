# Implementació — 6-migrate_workers_plan

## Resum executiu

Workers Celery amb paritat maxbunny per **push FCM** (RN-8), **syncacl** (RN-10) i listener Redis unificat (migrate_messaging §6). `persist_message` sense canvis funcionals. Endpoints REST de suport afegits a max-api per tokens push i ACL de context.

## Cobertura del spec

| RF | Implementació | Test | Manual |
|----|---------------|------|--------|
| RF-1 | `tasks/push.py`, `tasks/syncacl.py`, `redis_listener.py` | `test_push_task.py`, `test_syncacl_task.py`, `test_redis_listener.py` | M-1..M-3 |
| RF-2 | `api_client.py` + `instances.py` | `test_syncacl_task.py`, `test_tasks.py` | M-1 |
| RF-3 | Celery `max_retries=3` + backoff exponencial | `test_push_task.py` (retry path stub) | — |
| RF-4 | `push_service.py` sender exclusion + `#pushdebug` | `test_push_task.py::test_filter_tokens_*` | M-2 |
| RF-5 | `tasks/syncacl.py` + max-api `context_acl.py` | `test_syncacl_task.py`, `test_workers_support.py` | M-3 |
| RF-6 | `instances.py` (ja existent, 4 tenants test) | `test_tasks.py::test_tenant_registry` | — |
| RF-7 | `config.py` `firebase_file_path` / `cloudapis_config` | `test_send_push_skips_without_firebase` | M-2 |
| RF-9 | `logging` a `push_service.py`, `redis_listener.py` | — | — |
| RF-10 | `./init.sh` ratchet (no executat en aquesta sessió — brownfield) | pytest 29/29 | — |

## Fitxers nous/modificats

### max-workers (`packages/max-workers`)

| Fitxer | Acció |
|--------|-------|
| `src/max_workers/api_client.py` | **NOU** — REST httpx com a restricted_user |
| `src/max_workers/push_service.py` | **NOU** — FCM + iOS batchImport + RN-8 |
| `src/max_workers/maxcarrot.py` | unpack/normalize + `pack_message_ack` |
| `src/max_workers/config.py` | `firebase_file_path`, `cloudapis_config` |
| `src/max_workers/tasks/push.py` | implementació real |
| `src/max_workers/tasks/syncacl.py` | implementació real |
| `src/max_workers/redis_listener.py` | listener unificat 4 patrons Redis |
| `src/max_workers/tasks/conversations.py` | eliminat `run_redis_listener` |
| `src/max_workers/celery_app.py` | arrenca listener unificat |
| `pyproject.toml` | `firebase-admin`, `beautifulsoup4` |
| `tests/test_push_task.py` | **NOU** |
| `tests/test_syncacl_task.py` | **NOU** |
| `tests/test_redis_listener.py` | **NOU** |
| `tests/test_tasks.py` | actualitzat stubs → mocks reals |
| `tests/conftest.py` | `eager_celery` + env vars module-level |

### max-api (`packages/max-api`)

| Fitxer | Acció |
|--------|-------|
| `src/max_api/push_tokens.py` | **NOU** — queries Mongo tokens |
| `src/max_api/context_acl.py` | **NOU** — subscribe/unsubscribe/grant/revoke + create user |
| `src/max_api/routers/contexts.py` | tokens + subscriptions + permissions |
| `src/max_api/routers/conversations.py` | `GET .../tokens` |
| `src/max_api/routers/people.py` | `POST /people` |
| `tests/test_workers_support.py` | **NOU** — 5 tests unitaris |

## Verificació automàtica

```bash
cd max-platform/packages/max-workers && pytest tests -q
# 34 passed

cd max-platform/packages/max-api && pytest tests/test_workers_support.py -q
# 5 passed
```

## Post-fix (auditoria PO/guard)

- **PO-C1:** `publish_chat_notify` des de `persist_message` → pipeline FCM chat
- **G-C1:** `service_token()` usa `restricted_user_token` de instances.ini
- **G-C3:** resultats push sense device tokens
- **G-C4:** `_tenant_matches` a tots els canals Redis

## Desviacions

- **maxtweety** (RF-8): fora d'alcance MVP — no implementat (prioritat baixa per spec).
- **PRE smoke FCM/syncacl**: pendent ops (acceptance feature §10).
- `./init.sh` ratchet maxserver: no re-executat (canvis en repos max-platform separats).

## Riscos / següent pas

1. Smoke PRE: push FCM amb credencial Firebase staging + syncacl simulat.
2. PO/guard/reviewer code audit.
3. Publicar events `chat:*:notify` des de max-api post-persist (opcional — actualment gateway rep inbox STOMP).
