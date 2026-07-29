# Guard (code) — feature 6-migrate_workers_plan (re-auditoría POST-FIX)

**Veredicto:** APPROVED

## Resumen

Re-auditoría tras fixes G-C1 (`restricted_user_token` de `instances.ini`), G-C3 (resultats push sense device tokens), G-C4 (`_tenant_matches` a tots els canals Redis), pipeline FCM `publish_chat_notify` post-persist, i tests nous (`test_oauth_client`, `test_conversations_task`, `test_redis_listener` tenant mismatch). Els tres hallazgos HIGH del diff feature 6 estan **tancats o mitigats**; G-C2 (`token-bypass` ampli a Docker) es **defer** explícit a ops/PRE — preexistent feature 5, ja APPROVED amb firewall IP; el camí normal dels workers **no invoca bypass** gràcies a G-C1. `./init.sh` maxserver verd; pytest max-workers 34/34.

## Hallazgos — estat post-fix

| ID | Severidad previa | Estat | Verificació |
|----|------------------|-------|-------------|
| **G-C1** | HIGH | **CERRADO** | `oauth_client.py:26-31` — `service_token()` retorna `cfg.restricted_user_token` si present; `obtain_bypass_token` només si token buit. Tests: `test_oauth_client.py::test_service_token_uses_ini_token`, `test_service_token_fallback_bypass` (medichem amb token ini → bypass no cridat). Consumit a `api_client.py:29`, `conversations.py:50`. |
| **G-C2** | HIGH | **DEFERRED PRE/OPS** | `max-auth/oauth.py:47-71` — `token-bypass` accepta qualsevol `username` des de RFC1918 (`docker-compose.yml:32`, `.env.example:22`). **Preexistent feature 5** (`guard_code_migrate_apps.md` APPROVED amb IP allowlist nginx + app). **Mitigació feature 6:** workers usen JWT permanent d'ini (G-C1); bypass només bootstrap/rotació si token absent. Checklist PRE: restringir bypass a `restricted_user` per instància o IPs worker concretes (`deploy/nginx/README.md:46`). No bloqueja MVP local. |
| **G-C3** | MEDIUM | **CERRADO** | `push_service.py:263-271` — retorna `sent`/`failed`/`total` sense camp `token` ni llista per-dispositiu. Logs només comptadors (`logger.info` L256-261). |
| **G-C4** | MEDIUM | **CERRADO** | `redis_listener.py:26-65` — `_tenant_matches` comprova `tenant`/`domain`/`i` abans de `persist_message`, `notify_chat`, `notify_activity`, `process_acl`. Tests: `test_dispatch_rejects_tenant_mismatch` (activity), `test_dispatch_syncacl_rejects_domain_mismatch` (syncacl). |
| G-C5 | MEDIUM | **DEFERRED** | `test_workers_support.py` — 5 tests unitaris de lògica ACL/tokens; sense TestClient HTTP 403 per usuari widget. AuthZ implementada a `contexts.py:33-39`, `conversations.py:36`, `people.py:118-124` (`_require_service_or_manager` / equivalent). Patró paritat feature 5 (defer tests integració PRE). |
| G-C6 | LOW | **DEFERRED** | `api_client.py:56-93` — path components sense `urllib.parse.quote`. Risc baix amb usernames/hashs alfanumèrics legacy. |
| G-C7 | LOW | **DEFERRED** | `api_client.py:48` — `MaxApiError` inclou `response.text` complet en excepcions/logs Celery. Truncar en debt futur. |
| G-C8 | INFO | **CERRADO** | `restricted_user_token` obligatori a `instances.py:36-46` i consumit per `service_token()`. |
| G-C9 | INFO | **ACCEPTAT** | `BeautifulSoup(..., "html.parser")` — sense parser XML extern. |
| **G-C10** | — | **N/A post-fix** | Pipeline chat FCM: `conversations.py:82-93` → `notify.py:38-47` → listener `chat:*:notify` → `notify_chat`. Test: `test_persist_message_publishes_chat_notify`. |

## Cobertura vs guard_spec / spec

Auditoria basada en `specs/migrate_workers/spec.md` §5, §7, §8 (RF-2, RF-4, RF-5, RF-6) i RN-14 de `specs/DOMAIN.md`. No existeix `progress/guard_spec_006-migrate_workers_plan.md`.

| Garantia del spec | Estat |
|-------------------|-------|
| RF-2 multi-tenant (`MaxApiClient` + `get_tenant`) | ✅ |
| RF-4 push RN-8 (exclusió sender + `#pushdebug`) | ✅ + tests `_filter_tokens` |
| RF-5 syncacl REST + authz API | ✅ `_require_service_or_manager` |
| RF-6 `restricted_user` + token ini | ✅ G-C1 tancat |
| RN-14 token servei no revocable | ✅ JWT ini + max-auth bloqueja revoke `restricted_user` (feature 5) |
| Chat → FCM (`*.notifications` legacy) | ✅ `publish_chat_notify` post-fix |

## Anàlisi per àrea focus (post-fix)

### OAuth service token

- **Positiu:** Primera opció JWT permanent d'`instances.ini` (paritat maxbunny/chandler, spec §5). Headers OAuth alineats amb max-api.
- **Residual:** `obtain_bypass_token` disponible si token ini buit — acceptable per bootstrap; documentat a `manual_006` §Notas ops.

### FCM credential handling

- **Positiu:** Resultats Celery sense device tokens (G-C3). `PushSkipped` sense reintents infinit sense Firebase. Credencial singleton `_ensure_firebase`.
- **Residual:** Tokens transiten en memòria durant `_send_firebase` — esperat; no persistits al broker.

### syncacl REST authorization

- **Positiu:** Endpoints nous exigeixen OAuth + rol servei/manager. `VALID_PERMISSIONS` whitelist. `create_person` 403 si no servei/manager.
- **Residual:** G-C5 tests HTTP 403 deferits.

### Tenant isolation Redis

- **Positiu:** Validació consistent `_tenant_matches` a quatre patrons de canal. Model de confiança: Redis intern Docker — acceptable MVP local.
- **Residual:** Test explícit tenant mismatch `chat:*:notify` opcional (lògica compartida amb activity/syncacl).

### token-bypass (G-C2 deferit)

| Capa | Mitigació actual | Acció PRE/PRO |
|------|------------------|---------------|
| Workers feature 6 | JWT ini — bypass no usat en operació normal | Rotar token via ops si cal |
| max-auth | IP allowlist RFC1918 + nginx deny (feature 5) | Restringir a `restricted_user` o IPs worker |
| Threat model | Contenidor Docker compromès podria impersonar qualsevol usuari via bypass | Hardening debt separat (no feature 6 diff) |

## Dependencias (audit)

No executat `pip audit` en aquesta sessió (`firebase-admin`, `beautifulsoup4` a `pyproject.toml`). Recomanat abans cutover PRE — no bloqueja aprovació guard MVP local.

## Gate

| Comanda | Resultat |
|---------|----------|
| `./init.sh` (maxserver) | **OK** (ratchet verd) |
| `pytest packages/max-workers/tests` | **34 passed** |
| `pytest packages/max-api/tests/test_workers_support.py` | **5 passed** |

## Checklist codi

- [x] Endpoints syncacl/push tokens exigeixen OAuth + rol servei/manager
- [x] Permisos ACL amb whitelist (`VALID_PERMISSIONS`)
- [x] Consultes Mongo parametritzades (sense injection obvia)
- [x] Token servei conforme RN-14 / RF-6 (usa ini, bypass només fallback)
- [x] Device tokens no persistits en resultats Celery
- [x] Aïllament tenant Redis complet (`_tenant_matches` tots els canals)
- [x] Pipeline chat FCM post-persist (`publish_chat_notify`)
- [x] `./init.sh` verd
- [ ] Tests HTTP 403 integració max-api (G-C5 deferred)
- [ ] Hardening `token-bypass` username scope (G-C2 deferred PRE/ops)

## Deute seguritat documentat (no bloqueja MVP local)

1. **G-C2:** Restringir `token-bypass` a usuaris de servei per instància — debt ops/max-auth (heretat feature 5).
2. **G-C5:** Tests FastAPI 403 als endpoints workers-support — abans PRE o feature `debt`.
3. **G-C6/G-C7:** Path encoding + truncat errors — LOW, debt opcional.
