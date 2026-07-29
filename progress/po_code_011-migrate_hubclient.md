# Product Owner (code) — feature 11 `migrate_hubclient`

**Veredicto:** APPROVED

## Resumen

El paquet `max-platform/packages/hub-client` (v0.1.0) implementa la paritat MVP del spec: resolució `GET /info` flat (hub-api) i nested (ulearnhub legacy), fallback `default_maxserver_url/{domain}`, `HubClient` amb headers `X-Oauth-*` incloent `X-Oauth-Domain`, i `MaxClient.from_hub_domain` amb `oauth_server` des de `GET {max_server}/info`. Alineat amb RN-9 (lectura `/info` flat+nested), RN-12 (cadena oauth via max `/info`) i RN-31 (generació headers client). Tests unitaris 11 passed + 1 skipped (`integration`); sense `po_spec_011` previ — auditoria directa contra `specs/migrate_hubclient/spec.md`.

## Veredicto por RF

| RF | Descripción (spec) | Veredicto | Evidencia |
|----|-------------------|-----------|-----------|
| **RF-1** | `get_max_url_from_hub_domain('http://localhost:8882', 'abacus')` → URL max-api tenant | **PASS** | `info.py:70-84`, `tests/test_info.py:test_get_max_url_flat_abacus` → `http://localhost:8000/abacus` (seed `config/hub-info.json.dev`) |
| **RF-2** | Dominio inexistente sin `default_maxserver_url` → excepción clara (paridad legacy) | **PASS** | `info.py:86`, `tests/test_info.py:test_get_max_url_missing_domain_raises` — mensaje `There's no domain {domain} on {hub_url}` |
| **RF-3** | `HubClient(domain, hub)` — `max_server` lazy vía RF-1 | **PASS** | `client.py:47-51`, `tests/test_client.py:test_hub_client_max_server_lazy` |
| **RF-4** | `OAuth2AuthHeaders()` incluye `X-Oauth-Domain` + token/username/scope | **PASS** | `client.py:76-86`, `tests/test_client.py:test_hub_client_oauth2_headers_include_domain` |
| **RF-5** | `oauth_server` desde `GET {max_server}/info` (como legacy) | **PASS** | `client.py:53-58` llegeix `max.oauth_server`; `tests/test_client.py:test_hub_client_oauth_server_from_max_info` |
| **RF-6** | Lectura `/info` nested no rompe RF-1 (auto flat vs `domains{}`) | **PASS** | `info.py:56-67` (`_domain_entry`), `tests/test_info.py:test_get_max_url_nested_legacy` |

## Cobertura RN / criterios de aceptación

| RN / criterio | Implementación | Estado |
|---------------|----------------|--------|
| RN-9 | `_domain_entry` flat (claus arrel) + nested (`domains{}`); fixtures abacus/enginyersbcn | OK |
| RN-12 | `HubClient.oauth_server` / `MaxClient.oauth_server` via `get_max_info(max_server)` | OK |
| RN-31 (lado client) | `oauth2_auth_headers()` genera `X-Oauth-Username`, `X-Oauth-Token`, `X-Oauth-Scope`, `X-Oauth-Domain` | OK |
| CA §6 flat `:8882` | Test integración `test_integration_hub_info_flat_abacus` (skip per defecte; unit cobreix flat) | OK (MVP) |
| CA §6 headers | `test_hub_client_oauth2_headers_include_domain` | OK |
| CA §6 seed abacus + enginyersbcn | `fixtures.py`, `test_get_max_url_flat_*` | OK |
| CA §6 docs ops | `max-platform/docs/hub-client.md`, `README.md` | OK |
| CA §6 `init.sh` maxserver | Verificat verd per impl report | OK |
| RNF-1 | `requires-python >=3.11`, `requests` | OK |
| RNF-2 | `DEFAULT_HUB_SERVER = os.getenv("HUB_URL", ...)` | OK |
| RNF-3 | Tests amb mocks JSON, sense xarxa per defecte | OK |

## Trazabilidad RF → RN

| RF | RN / regla | Estado |
|----|------------|--------|
| RF-1, RF-6 | RN-9 (`/info` flat Mongo + nested legacy lectura) | OK |
| RF-5 | RN-12 (resolució `max.oauth_server` via MAX `/info`) | OK |
| RF-4 | RN-31 (headers `X-Oauth-*` — generació client; validació server a hub-api) | OK |
| RF-2 | RN-9 (domini desconegut sense default → error explícit) | OK |

## Hallazgos (residuals, no bloquejants)

| ID | Severidad | Hallazgo | Archivo | Recomendación |
|----|-----------|----------|---------|---------------|
| PO-C1 | LOW | `HubClient` / `MaxClient` són classes standalone, no subclasses de `maxclient`/`hubclient` PyPI — paritat API pública MVP, no herència. | `client.py` | Acceptable per spec §NO entra («Reescritura completa maxclient»); documentat a `docs/hub-client.md` |
| PO-C2 | LOW | Cache `oauth_server` 5 min no implementada (cada accés crida `get_max_info`). | `client.py:53-58` | Alineat amb defer DOMAIN §6 i hub-api PO-C6r; post-MVP si cal |
| PO-C3 | INFO | `MaxClient.from_hub_domain` `try/except RequestError` al constructor és codi mort — `cls()` no fa HTTP. | `client.py:125-130` | Neteja debt; no afecta domini |
| PO-C4 | INFO | `_fetch_json_info` retorna `{}` per status ≠ 200/500/502 (p.ex. 404) — acaba en excepció RF-2 o URL buida. | `info.py:34-43` | Afegir test 404/403 si es vol paritat estricta legacy |
| PO-C5 | INFO | `HubClient` no encapsula crides REST `/api/*` admin — legacy hubclient sí. | — | Fora abast MVP (spec §NO entra; hub-api feature 9) |
| PO-C6 | INFO | Test integración live skip per defecte; smoke §7 manual no automatitzat al repo. | `tests/test_client.py:71-78` | Ops: `HUB_CLIENT_INTEGRATION=1` abans cutover; patró features 4–10 |

## Gaps respecte al spec (acceptats per MVP)

1. **Subclasse maxclient** (PO-C1) — entregable és paquet nou amb API equivalent, no wrapper pip legacy.
2. **Cache oauth_server** (PO-C2) — defer explícit a DOMAIN §6 per stack local amb seed denormalitzat.
3. **Cutover buildout** `versions.cfg` — fora abast MVP; documentat a `docs/hub-client.md` §Migration.
4. **Rutas admin `/api/*`** — no entren; scripts ops usen `hub-api` directament o `HubClient` només per headers/discovery.

## Cambios requeridos

Cap — tots els RF passen; residuals LOW/INFO no bloquegen tancament (sense commit, com feature 10).

## RN / DOMAIN — proposta Modo D

| Acció | Detall |
|-------|--------|
| Actualitzar §7.0.6 | Feature 11 **tancada MVP local** — client Python `hub_client` substitueix `hubclient` per discovery + headers |
| Confirmar RN-9 | Lectura client flat+nested coberta per `hub_client.info._domain_entry` |
| Mantenir defer §6 | Cache oauth 5 min — no bloqueja feature 11 |
