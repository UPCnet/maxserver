# Guard (code) — feature 9 `migrate_hub_api_admin`

**Veredicto:** APPROVED

## Resumen

Re-auditoría tras correcciones en `auth.py` y `exceptions_store.py`: los hallazgos **CRITICAL** (G-C1) y **HIGH** (G-C2) de la pasada anterior están cerrados en código. RBAC usa solo `hub.admin_users` tras `checktoken` OK; la validación OAuth replica el contrato Osiris (form `access_token` + `username` + `scope`); scope `widgetcli` obligatorio; dominio sin `oauth_server` resoluble → 401 (no bypass). Hash de excepciones validado antes de `glob`. `./init.sh` verde; **14** pytest hub-api pasan, incluyendo regresión `X-Oauth-Roles: Manager` → 403 y scope prohibido → 403.

## Hallazgos (re-auditoría)

| ID | Severidad | OWASP/CWE | Hallazgo | Archivo:línea | Estado |
|----|-----------|-----------|----------|---------------|--------|
| G-C1 | ~~CRITICAL~~ | A01 / CWE-269 | ~~RBAC confiaba en `X-Oauth-Roles` del cliente~~ | `auth.py` | **CERRADO** — solo `store.get_user_roles()` tras token válido; sin `_parse_roles` ni header de roles |
| G-C2 | ~~HIGH~~ | A07 / CWE-287 | ~~`checktoken` JSON incorrecto; bypass si `oauth_server` vacío~~ | `auth.py:27-61`, `83-90` | **CERRADO** — `client.post(..., data={"access_token", "username", "scope"})`; cache TTL; 401 si falta `oauth_server` |
| G-C3 | ~~MEDIUM~~ | A01 / CWE-22 | ~~`glob` sin validar `hash` en exceptions~~ | `exceptions_store.py:17-28`, `51-75` | **CERRADO** — `HASH_RE = ^[a-fA-F0-9]{8,64}$`; GET → 400 si inválido |
| G-C4 | ~~MEDIUM~~ | A07 | ~~Sin validación scope `widgetcli`~~ | `auth.py:76-78` | **CERRADO** — 403 si scope ≠ `widgetcli` |
| G-C5 | **LOW** | A05 | `skip_token_check` / `dev_accept_token` sin guard de arranque en producción | `config.py:16-17`, `auth.py:35-36` | Abierto — mitigado por compose default `false` y uso exclusivo en pytest (`conftest.py:67`); recomendado fallar arranque si `ENV=production` |
| G-C6 | **INFO** | — | `syncacl` ahora usa `require_authenticated` (no Manager) | `routers/api.py:96-108` | **Mejorado** — paridad legacy `execute_service`; más permisivo que la pasada anterior (aceptable) |
| G-C7 | **INFO** | — | syncacl Redis tenant `syncacl:{domain}` | `services/syncacl.py:49-57` | OK |
| G-C8 | **INFO** | — | Mongo parametrizado; índice único `(domain, username)` | `store.py:24-28`, `194-198` | OK |
| G-C9 | **INFO** | — | Sin test de integración mock `httpx` que aserte payload form a `checktoken` | `tests/test_admin_api.py` | Recomendado — no bloqueante; código alineado con `max-api/auth.py:55-62` |
| G-C10 | **INFO** | — | DELETE `/api/exceptions/{hash}` con hash inválido → 404 (GET → 400) | `exceptions_store.py:65-69`, `routers/api.py:255-258` | Inconsistencia menor de API; sin impacto de traversal |

## Cobertura vs guard_spec

| Garantía spec (guard_spec) | Estado en código |
|----------------------------|------------------|
| G-S1 — checktoken obligatorio (RF-7) | ✅ Form Osiris + username + scope; sin bypass si dominio existe |
| G-S2 — Manager en seed, no `restricted` | ✅ Seed `hubadmin` + test `test_users_list` |
| G-S3 — syncacl tenant Redis | ✅ Canal `syncacl:{domain}` + campo `domain` en mensaje |
| G-S4 — logs syncacl sin PII verbose | ✅ Sin logging de tokens/ACL |
| G-S5 — exceptions sin path traversal | ✅ `HASH_RE` antes de `glob`/`os.remove` |
| G-S6 — bug `deployments['test']` corregido | ✅ `assign_component_to_domain` |
| RF-6..9 — headers OAuth + Manager RBAC | ✅ Headers + RBAC solo Mongo |
| RF-23 — formato Redis process_acl | ✅ Estructura compatible workers |
| RF-24 — sin AMQP | ✅ Solo `redis.publish` |

## Tests de seguridad verificados

| Caso | Test | Resultado |
|------|------|-----------|
| Sin headers OAuth | `test_unauthorized_without_headers` | 401 |
| Token OK + `X-Oauth-Roles: Manager` sin entrada `admin_users` | `test_forbidden_without_manager` | 403 |
| Scope `admincli` | `test_forbidden_scope` | 403 |
| Suite completa | `pytest tests/` | 14 passed |

## Dependencias

No se ejecutó `pip audit` en este pase. Sin dependencias nuevas en el diff de seguridad (`httpx`, `pymongo`, `redis` — versiones en `pyproject.toml` sin CVE nuevas introducidas por esta feature).

## init.sh

`./init.sh` en raíz maxserver: **OK** (exit 0).

## Cambios recomendados (no bloqueantes)

1. Guard de arranque: rechazar `skip_token_check`/`dev_accept_token` cuando `ENV=production`.
2. Test mock `httpx` que verifique POST form a `/checktoken` (paridad explícita con max-api).
3. Unificar 400 vs 404 en DELETE exceptions con hash inválido.
4. Rate limit `/api/*` — deuda PRE (guard_spec).
