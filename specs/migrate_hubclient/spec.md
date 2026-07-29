# Spec — migrate_hubclient: cliente Python hub → hub-api

- **Feature id:** 11
- **Estado del spec:** spec_ready
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Dependencias:** features **5** (`GET /info` hub-api), **9** (Mongo `hub`, contrato flat), **10** (UI — no bloqueante)

## 1. Contexto y objetivo

**hubclient** (PyPI/git `UPCnet/hubclient` v1.2) extiende **maxclient** para scripts ops (`maxscripts`) y herramientas backend:

- Resuelve `max_server_url` vía `GET {hub}/info` + dominio
- Añade header `X-Oauth-Domain` en `OAuth2AuthHeaders()`
- Expone rutas admin hub (`/api/domains`, …) vía `HubClient`

El legacy `get_max_url_from_hub_domain()` espera `/info` **nested** (`hub_info['domains'][domain]['max_server_url']`). El **hub-api nuevo** devuelve contrato **flat** (claves dominio en raíz: `abacus`, `enginyersbcn`, …) — ver feature 9 RF-4 y `tests/contract/v3/test_phase_b_hub.py`.

**Objetivo:** paquete Python en `max-platform` (recomendado `packages/hub-client`) con paridad API pública de hubclient 1.2, compatible con hub-api local `:8882` / `:8090`, sin depender del repo git legacy en runtime nuevo.

## 2. Alcance

### Entra (MVP)

- **`get_hub_info(hub_url)`** — `GET /info`, manejo 200/500 como legacy
- **`get_max_url_from_hub_domain(hub_url, domain)`** — soporta:
  - **Flat** (hub-api): `hub_info[domain]['max_server_url']`
  - **Nested** (ulearnhub ZODB): `hub_info['domains'][domain]['max_server_url']` (retrocompat lectura)
  - **Fallback** `default_maxserver_url` + `/{domain}` si dominio ausente pero hay default (paridad maxclient)
- **`HubClient`** — subclase maxclient con `OAuth2AuthHeaders()` incluyendo `X-Oauth-Domain`
- **`MaxClient.from_hub_domain(domain, hub=...)`** — factory equivalente (re-export o thin wrapper)
- Tests unitarios con respuestas JSON flat (seed abacus/enginyersbcn) + un caso nested legacy
- Test integración opcional contra hub-api docker `:8882/info` (marcador `integration`)
- Documentación uso en `docs/hub-client.md` (scripts ops, variable `HUB_URL`)

### NO entra

- Reescritura completa de **maxclient** (dependencia pip/git)
- Rutas admin `/api/*` nuevas — ya en hub-api feature 9
- Cambios **ushare** / app móvil (solo beneficia del mismo `/info`)
- Publicación PyPI separada (MVP: paquete monorepo max-platform)
- Cutover buildout maxserver (`versions.cfg` hubclient) — documentar migración, no obligatorio en MVP

## 3. Requisitos funcionales

- **RF-1** — `get_max_url_from_hub_domain('http://localhost:8882', 'abacus')` → URL max-api del tenant (p. ej. `http://localhost:8880/abacus` o valor seed).
- **RF-2** — Dominio inexistente sin `default_maxserver_url` → excepción clara (mensaje paridad legacy).
- **RF-3** — `HubClient(domain='abacus', hub='http://localhost:8882')` — propiedad `max_server` lazy resuelve vía RF-1.
- **RF-4** — `HubClient.OAuth2AuthHeaders()` incluye `X-Oauth-Domain: abacus` además de token/username/scope.
- **RF-5** — `HubClient.oauth_server` resuelve desde `GET {max_server}/info` (max-api) como legacy.
- **RF-6** — Lectura `/info` nested legacy no rompe RF-1 (detección automática flat vs `domains{}`).

## 4. Requisitos no funcionales

- **RNF-1** — Python ≥3.11, dependencia `requests` (alineado maxclient).
- **RNF-2** — Sin credenciales embebidas; `HUB_URL` configurable.
- **RNF-3** — Tests sin red por defecto (fixtures JSON).

## 5. Ubicación y entregables

| Artefacto | Ruta propuesta |
|-----------|----------------|
| Paquete | `max-platform/packages/hub-client/` |
| Módulo | `hub_client/__init__.py`, `hub_client/info.py`, `hub_client/client.py` |
| Tests | `packages/hub-client/tests/` |
| Docs | `max-platform/docs/hub-client.md` |

Alternativa descartada MVP: parche in-place en `maxserver` sin paquete nuevo — peor para stack docker unificado.

## 6. Criterios de aceptación (feature_list)

- [ ] `get_max_url_from_hub_domain()` funciona contra hub-api local `:8882` (flat)
- [ ] Headers `X-Oauth-Domain` paridad legacy en `HubClient`
- [ ] Tests con seed abacus + enginyersbcn
- [ ] Documentación scripts ops
- [ ] `maxserver/./init.sh` verde (ratchet — solo harness; código en max-platform)

## 7. Smoke manual

```bash
cd max-platform && docker compose up -d hub-api nginx
cd packages/hub-client && pytest -q
python -c "
from hub_client import get_max_url_from_hub_domain
print(get_max_url_from_hub_domain('http://localhost:8882', 'abacus'))
print(get_max_url_from_hub_domain('http://localhost:8882', 'enginyersbcn'))
"
```

## 8. Referencias

- [hubclient `__init__.py`](https://github.com/UPCnet/hubclient)
- [maxclient `get_max_url_from_hub_domain`](https://github.com/UPCnet/maxclient)
- `max-platform/tests/contract/v3/test_phase_b_hub.py`
- `specs/migrate_hub_api_admin/spec.md` § G-2 flat vs nested
