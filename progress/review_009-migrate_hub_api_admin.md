# Review — feature 9 `migrate_hub_api_admin`

**Veredicto:** APPROVED

**Data:** 2026-07-10  
**Scope:** MVP local abacus + enginyersbcn — backend hub-api REST admin (sense UI feature 10)

---

## Precondiciones harness

| Agente | Archivo | Veredicto |
|--------|---------|-----------|
| product-owner (code) | `progress/po_code_migrate_hub_api_admin.md` | APPROVED |
| guard (code) | `progress/guard_code_migrate_hub_api_admin.md` | APPROVED |
| accessibility (code) | — | N/A (API FastAPI; sense superfície UI) |
| lead-designer (audit) | — | N/A (feature backend; UI → feature 10) |

---

## Gate automático

| Gate | Resultat | Evidència |
|------|----------|-----------|
| `./init.sh` (maxserver) | exit 0 | Verificat reviewer 2026-07-10 |
| `./init-brownfield.sh` ratchet | exit 0 — 5 mètriques OK | Verificat reviewer 2026-07-10 |
| hub-api pytest | **14 passed** | `max-platform/packages/hub-api` |

---

## Cobertura del spec

| RF | Requisit | Implementació | Test / evidència | Estat |
|----|----------|---------------|------------------|-------|
| RF-1 | Mongo `hub` + col·leccions | `store.py` (`HubStore`), `db.py` | `conftest.py` `seeded_store` | ✅ |
| RF-2 | `seed-hub-mongo.py` | `max-platform/scripts/seed-hub-mongo.py` | script + `seed_from_defaults()` | ✅ |
| RF-3 | Seed idempotent | `replace_one(..., upsert=True)` a store | codi; re-run manual §prereqs | ✅ MVP |
| RF-4 | `GET /info` flat | `seed.py:get_info`, `store.build_info_payload` | `test_info.py::test_info_endpoint`, `test_active_domain_count` | ⚠️ PARCIAL — `styles` no projectat (PO-C8 defer MVP) |
| RF-5 | Dominis obsolets exclosos | `domains.OBSOLETE_DOMAIN_KEYS`, `list_active_domains` | `domain_keys()` a tests info; filtre seed | ✅ |
| RF-6 | Headers `X-Oauth-*` | `auth.py:_resolve_auth` | `test_unauthorized_without_headers` | ✅ |
| RF-7 | `checktoken` Osiris | `auth.py:27-61` form `access_token`+`username`+`scope` | codi + `SKIP_TOKEN_CHECK` a fixtures; sense mock httpx (PO-C10r) | ⚠️ MVP — resolució dinàmica `GET max-api/info` defer (PO-C6r) |
| RF-8 | Rol Manager des Mongo | `store.get_user_roles`, `require_manager` | `test_forbidden_without_manager` (ignora `X-Oauth-Roles`) | ✅ |
| RF-9 | 401/403 paritat | `auth.py`, `api.py` | `test_unauthorized_*`, `test_forbidden_*` | ✅ |
| RF-10 | `GET /api/domains` | `api.py:51-53` | `test_domains_list` | ✅ |
| RF-11 | `POST /api/domains` | `api.py:56-64` (409 duplicat) | impl; sense pytest dedicat | ⚠️ impl OK — deute test §6 spec |
| RF-12 | `GET /api/domains/{d}` | `api.py:66-76` | `test_domain_get`, `test_domain_get_unknown` | ✅ |
| RF-13 | `POST .../components` (fix bug) | `store.assign_component_to_domain` usa `deployment` del `component_id` | impl; sense pytest dedicat | ⚠️ impl OK — G-S6 guard_spec verificat a codi |
| RF-14 | `GET /api/users` | `api.py:114-116` | `test_users_list` | ✅ |
| RF-15 | `POST /api/users` | `api.py:119-127` | impl; sense pytest | ⚠️ deute test |
| RF-16 | `PUT .../roles/{role}` | `api.py:130-142` (201/200) | impl; sense pytest | ⚠️ deute test |
| RF-17 | `DELETE .../roles/{role}` | `api.py:145-156` (204) | impl; sense pytest | ⚠️ deute test |
| RF-18 | `GET /api/deployments` | `api.py:162-166` | `test_deployments_list` | ✅ |
| RF-19 | `POST /api/deployments` | `api.py:169-179` | impl; sense pytest | ⚠️ deute test |
| RF-20 | `GET /api/deployments/{d}` | `api.py:182-191` | impl; sense pytest | ⚠️ deute test |
| RF-21 | `POST .../components` | `api.py:194-210` | impl; sense pytest | ⚠️ deute test |
| RF-22 | `GET /api/components` | `component_catalog.py` | `test_components_catalog` | ✅ |
| RF-23 | `syncacl` → Redis | `services/syncacl.py`, `api.py:96-108` | `test_syncacl_publishes`; MVP subscribe+grant (defer unsubscribe/revoke/LDAP) | ✅ MVP |
| RF-24 | Sense AMQP | només `redis.publish` | grep sense rabbit/pika a hub-api | ✅ |
| RF-25 | `syncldapgroup` → 501 | `api.py:220-224` | impl; sense pytest | ⚠️ defer spec §2 — codi 501 present |
| RF-26 | `GET /api/exceptions` | `exceptions_store.list_exceptions` | impl; sense pytest | ⚠️ deute test |
| RF-27 | `GET /api/exceptions/{hash}` | `exceptions_store.get_exception` + `HASH_RE` | impl; G-S5 guard | ⚠️ deute test |
| RF-28 | `DELETE /api/exceptions/{hash}` | `exceptions_store.delete_exception` | impl; G-S5 guard | ⚠️ deute test |
| RF-29 | Manager seed local | `seed-hub-mongo.py` LOCAL_MANAGERS + conftest | `test_users_list` (`hubadmin`) | ✅ |
| RF-30 | Smoke domain abacus URLs | `store.domain_as_dict` | `test_domain_get` (`max` local); manual §2 | ✅ |

**NO entra (spec §2):** UI Angular, hubclient, cookie login, syncldapgroup complet, cutover ZODB — **no implementat** ✅

---

## Smoke manual

| ID | Pas | RF | Estat |
|----|-----|-----|-------|
| M-1 | Health + `/info` keys | RF-4 | ✅ passos reproduïbles (`manual_009` §1) |
| M-2 | Auth Manager GET domain | RF-6..9, RF-30 | ✅ §2 |
| M-3 | syncacl Redis | RF-23 | ✅ §3 |
| M-4 | Llista dominis | RF-10 | ✅ §4 |

Mutacions POST/PUT/DELETE i exceptions: **no** al manual — cobertes per codi + deute test documentat (no bloqueja MVP brownfield; patró review feature 5/7).

---

## Checkpoints

### C0 — Spec-first
- [x] Spec `specs/migrate_hub_api_admin/spec.md` + `spec_ready` abans impl
- [x] RF-n amb implementació; lectura/auth/syncacl amb pytest + manual
- [x] Cap element «NO entra» implementat

### C1 — Arnés
- [x] `./init.sh` verd
- [x] Codi a `max-platform/packages/hub-api` (patró brownfield features 5–8)

### C2 — Estat coherent
- [x] Feature 9 única `in_progress`
- [x] 14 tests hub-api passen

### C3 — Arquitectura
- [x] Capes: routers → store/services; auth aïllat; sense duplicar JWT
- [x] syncacl delega a Redis/workers (RN-10)

### C4 — Verificació
- [x] Tests paquet + manual API documentat
- [x] Auth edge cases (401, 403 scope, 403 sense Manager)

### C5 — Tancament sessió
- [x] Ratchet verd
- [ ] `progress/history.md` — pendent post `feature-close.sh`
- [ ] Commit — decisió humana

### P0 — Product-owner
- [x] `po_code` APPROVED; RN-30 proposada Modo D

### S0 — Guard
- [x] `guard_code` APPROVED; G-C1/G-C2 CRITICAL/HIGH tancats

### A0 / D0
- [x] N/A (sense UI)

---

## Hallazgos residuals (no bloquejants)

1. **Tests mutacions/exceptions** — ampliar pytest per RF-11, RF-13, RF-15–17, RF-19–21, RF-25–28 (spec §6).
2. **Mock httpx checktoken** — test aïllat paritat `max-api` (PO-C10r, G-C9).
3. **`styles` a `/info`** — PO-C8 defer MVP.
4. **syncacl complet** — unsubscribe/revoke + LDAP (PO-C7r).
5. **Guard arranque** — rebutjar `skip_token_check` si `ENV=production` (G-C5 LOW).
6. **Contract golden** — `test_hub_api_admin.py` (PO-C9r).

---

## Cierre

APPROVED per tancament MVP local. Següent: `product-owner` Modo D (RN-30 → `specs/DOMAIN.md`) → `./scripts/feature-close.sh 9-migrate_hub_api_admin`.
