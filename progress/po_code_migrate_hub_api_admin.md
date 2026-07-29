# Product Owner (code) — feature 9 `migrate_hub_api_admin`

**Veredicto:** APPROVED

## Resumen

La re-auditoria confirma que els **bloquejants de domini** de la revisió anterior estan corregits a `max-platform/packages/hub-api`: `checktoken` amb form Osiris (paritat `max-api`), RBAC **només** des de `hub.admin_users` (cap lectura de `X-Oauth-Roles`), scope `widgetcli` rebutjat abans de checktoken (RN-1), cache TTL 60s (RN-2), `syncacl` amb `require_authenticated` (legacy `Authenticated`/`execute_service`), i validació de hash a exceptions. La implementació cobreix el MVP admin hub local (abacus + enginyersbcn) alineat amb RN-9, RN-10 i RF-1..RF-30 del spec, amb deferrals documentats acceptables per brownfield.

## Cobertura RN / RF

| RN o RF | Implementación | Estado |
|---------|----------------|--------|
| RF-1..3 | `HubStore`, `seed-hub-mongo.py`, índex únic `admin_users` | OK |
| RF-4, RF-5 | `build_info_payload()`, `OBSOLETE_DOMAIN_KEYS`, `get_info()` fallback | PARCIAL — `styles` no projectat (PO-C8 defer MVP) |
| RF-6..9 | `hub_api/auth.py` — form checktoken, scope, cache, Mongo roles | **OK** — fixes PO-C1..C4 |
| RF-10..13 | `routers/api.py` + `assign_component_to_domain` | OK |
| RF-14..17 | CRUD usuaris hub, format `roles: [{role, active}]` | OK |
| RF-18..22 | deployments/components + catàleg | OK |
| RF-23..24 | `services/syncacl.py` → `syncacl:{domain}`; `require_authenticated` | OK (MVP subscribe+grant; defer unsubscribe/revoke) |
| RF-25 | `syncldapgroup` → 501 | OK |
| RF-26..28 | `exceptions_store.py` + `_validate_hash` | OK |
| RF-29..30 | seed `hubadmin`; test `test_domain_get` URLs local | OK |
| RN-1 | Scope `widgetcli` → 403 si ≠ | OK (`auth.py:76-78`) |
| RN-2 | Cache checktoken 60s | OK (`oauth_cache_ttl_seconds=60`, `_token_cache`) |
| RN-9 | `/info` flat des de Mongo o seed | OK |
| RN-10 | publish Redis format compatible `process_acl` | OK |
| RN-30 (po_spec) | `hubadmin` ≠ `restricted`; Manager només Mongo | OK — `test_forbidden_without_manager` ignora `X-Oauth-Roles` |

## Verificació fixes respecte auditoria anterior

| ID anterior | Estat | Evidència |
|-------------|-------|-----------|
| PO-C1 HIGH | **Corregit** | `auth.py:47-53` — `data={"access_token", "username", "scope"}` |
| PO-C2 HIGH | **Corregit** | `x_oauth_username` passat a `_check_token` |
| PO-C3 MEDIUM | **Corregit** | `scope != "widgetcli"` → 403 abans de checktoken |
| PO-C4 MEDIUM | **Corregit** | `_token_cache` + `oauth_cache_ttl_seconds: int = 60` |
| PO-C5 MEDIUM | **Corregit** | `domain_service` usa `require_authenticated` (`api.py:101`) |
| PO-C6 MEDIUM | **Millorat** | Sense oauth configurat → 401 (`auth.py:84-88`); defer resolució `GET max-api/info` cache 5 min |
| PO-C7 LOW | **Defer MVP** | syncacl només subscribe+grant; documentat a impl |
| PO-C8 LOW | **Obert** | `styles` absent a `build_info_payload` |
| PO-C9 LOW | **Defer** | contract `test_hub_api_admin.py` no al repo |
| PO-C10 LOW | **Parcial** | tests 403 sense Manager + scope (`test_admin_api.py:75-90`); encara `SKIP_TOKEN_CHECK=true` sense mock httpx |

## Hallazgos (residuals, no bloquejants)

| ID | Severidad | Hallazgo | Archivo | Recomendación |
|----|-----------|----------|---------|---------------|
| PO-C6r | LOW | RF-7 complet: resolució `oauth_server` via `GET {max_server}/info` + cache 5 min no implementada; MVP local usa `oauth_server_url` denormalitzat o heurística `_default_oauth_from_max`. | `store.py:173-181` | Post-MVP prod o feature ops; seed local suficient per RF-30 |
| PO-C7r | LOW | syncacl MVP sense unsubscribe/revoke ni expansió LDAP grups. | `services/syncacl.py` | Mantenir defer; ampliar quan hi hagi `ldapserver` + paritat legacy |
| PO-C8r | LOW | `styles` per domini no projectat a `/info`. | `store.py:48-63` | Feature futura o ampliació RF-4 si ushare ho requereix |
| PO-C9r | INFO | Contract tests golden admin no presents. | `max-platform/tests/contract/` | Afegir en debt/chore o smoke CI |
| PO-C10r | INFO | Tests unitaris sense mock httpx de checktoken real; auth desactivada en fixtures. | `tests/conftest.py:67` | Afegir test aïllat `auth._check_token` amb `respx`/`httpx` mock |

## Gaps respecte al spec (acceptats per MVP)

1. Resolució oauth dinàmica max-api `/info` (PO-C6r) — no bloqueja stack Docker local amb seed.
2. syncacl funcional parcial vs legacy `SyncACL` complet (PO-C7r) — explícit al spec §2 defer.
3. `styles` a `/info` (PO-C8r) — baixa prioritat ushare local.
4. Cobertura contract/mock checktoken (PO-C9r, PO-C10r) — qualitat, no regla de domini.

## RN proposada Modo D (incorporar a DOMAIN.md)

| RN | Enunciat |
|----|----------|
| RN-30 | Usuari **Manager** del hub (per domini, `hub.admin_users`) és independent de l'usuari de servei MAX (`restricted_user`, RN-14/15) i **no** es deriva dels headers OAuth (`X-Oauth-Roles` ignorat); només Mongo autoritza mutacions admin `/api/*` excepte `syncacl` (token vàlid + scope `widgetcli`, paritat `execute_service` legacy) |
