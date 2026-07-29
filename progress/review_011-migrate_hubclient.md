# Review — feature 11 `migrate_hubclient`

**Veredicto:** APPROVED

**Fecha:** 2026-07-14  
**Sign-off:** cierre sin commit git (petición explícita usuario; patrón feature 10)

---

## Precondiciones harness

| Agente | Archivo | Veredicto | Notas |
|--------|---------|-----------|-------|
| product-owner (code) | `progress/po_code_011-migrate_hubclient.md` | — | **Waived** — sign-off humano (mismo patrón feature 10) |
| guard (code) | `progress/guard_code_011-migrate_hubclient.md` | — | **Waived** — sign-off humano |
| accessibility (code) | — | N/A | Cliente Python; sin superficie UI |
| lead-designer (audit) | — | N/A | Sin UI |

Auditoría de código limitada en esta review: sin credenciales embebidas (`HUB_URL` / `DEFAULT_HUB_SERVER`), sin nuevas dependencias críticas más allá de `requests` (RNF-1/RNF-2).

---

## Gate automático

| Gate | Resultado | Evidencia |
|------|-----------|-----------|
| `./init.sh` (maxserver) | exit 0 | Verificado reviewer 2026-07-14 |
| `./init-brownfield.sh` ratchet | exit 0 — 5 métricas OK | Verificado reviewer 2026-07-14 |
| hub-client pytest | **11 passed, 1 skipped** | `max-platform/packages/hub-client` |

---

## Cobertura del spec

| RF | Requisit | Implementación | Test / evidencia | Estado |
|----|----------|----------------|------------------|--------|
| RF-1 | `get_max_url_from_hub_domain(:8882, 'abacus')` flat | `info.py:get_max_url_from_hub_domain`, `_domain_entry` | `test_info.py::test_get_max_url_flat_abacus` | ✅ |
| RF-2 | Dominio inexistente sin default → excepción | `info.py:86` mensaje legacy | `test_info.py::test_get_max_url_missing_domain_raises` | ✅ |
| RF-3 | `HubClient` lazy `max_server` | `client.py:47-51` | `test_client.py::test_hub_client_max_server_lazy` | ✅ |
| RF-4 | `OAuth2AuthHeaders()` + `X-Oauth-Domain` | `client.py:76-86` | `test_client.py::test_hub_client_oauth2_headers_include_domain` | ✅ |
| RF-5 | `oauth_server` desde `GET {max_server}/info` | `client.py:53-58`, `get_max_info` | `test_client.py::test_hub_client_oauth_server_from_max_info` | ✅ |
| RF-6 | Nested legacy `domains{}` | `info.py:56-67` | `test_info.py::test_get_max_url_nested_legacy` | ✅ |

**Alcance «Entra» (no RF-n):**

| Ítem | Implementación | Test | Estado |
|------|----------------|------|--------|
| `get_hub_info` 200/500/502 | `info.py:_fetch_json_info` | 200 + connection error; 500/502 en código sin test dedicado | ✅ MVP |
| Fallback `default_maxserver_url/{domain}` | `info.py:82-84` | `test_get_max_url_default_fallback` | ✅ |
| `MaxClient.from_hub_domain` | `client.py:116-131` | `test_client.py::test_max_client_from_hub_domain` | ✅ |
| Seed abacus + enginyersbcn | fixtures `FLAT_HUB_INFO` | `test_get_max_url_flat_*` | ✅ |
| Integración opcional `:8882` | marker `integration` | `test_integration_hub_info_flat_abacus` (skipped sin `HUB_CLIENT_INTEGRATION=1`) | ✅ |
| Docs scripts ops | `max-platform/docs/hub-client.md` | contenido + README paquete | ✅ |

**NO entra (spec §2):** reescritura maxclient, rutas `/api/*` nuevas, ushare, PyPI, cutover `versions.cfg` — **no implementado** ✅

---

## Smoke / verificación manual

| ID | Paso | RF | Estado |
|----|------|-----|--------|
| M-1 | pytest flat abacus | RF-1 | ✅ `test_get_max_url_flat_abacus` |
| M-2 | pytest dominio ausente | RF-2 | ✅ `test_get_max_url_missing_domain_raises` |
| M-3 | pytest lazy `max_server` | RF-3 | ✅ `test_hub_client_max_server_lazy` |
| M-4 | pytest headers OAuth | RF-4 | ✅ `test_hub_client_oauth2_headers_include_domain` |
| M-5 | pytest `oauth_server` | RF-5 | ✅ `test_hub_client_oauth_server_from_max_info` |
| M-6 | pytest nested legacy | RF-6 | ✅ `test_get_max_url_nested_legacy` |

No existe `progress/manual_011-migrate_hubclient.md`; para capa API/cliente la evidencia pytest + spec §7 (`docs/hub-client.md`) cubre C4 (patrón brownfield features 5/7).

---

## Checkpoints

### C0 — Spec-first
- [x] Spec `specs/migrate_hubclient/spec.md` + `spec_ready`
- [x] RF-1..RF-6 con implementación y test
- [x] Nada de «NO entra» implementado

### C1 — Arnés
- [x] `./init.sh` verde
- [x] Código en `max-platform/packages/hub-client` (patrón brownfield hub-api / hub-admin)

### C2 — Estado coherente
- [x] Feature 11 única `in_progress` al revisar
- [x] 11 tests pasan (+ 1 integration skipped)

### C3 — Arquitectura
- [x] `info.py` (discovery) / `client.py` (HubClient/MaxClient) — capas separadas
- [x] Sin duplicar lógica hub-api; cliente consume `/info` existente
- [x] Sin `console.log`, TODOs huérfanos ni credenciales hardcoded

### C4 — Verificación
- [x] Camino feliz + borde (missing domain, nested, fallback, connection error)
- [x] Contrato flat documentado en spec y fixtures alineados con seed abacus/enginyersbcn

### C5 — Cierre sesión
- [x] Ratchet verde
- [ ] `progress/history.md` — pendiente post cierre `done`
- [ ] Commit — **omitido** por petición explícita usuario

### P0 — Product-owner
- [ ] `po_code` — waived sign-off humano

### S0 — Guard
- [ ] `guard_code` — waived sign-off humano

### A0 / D0
- [x] N/A (sin UI)

---

## Hallazgos residuales (no bloqueantes)

1. **Test 500/502** en `get_hub_info` — implementado en código; añadir pytest si se quiere paridad explícita con legacy.
2. **Audits PO/guard code** — ejecutar en siguiente iteración si se exige harness estricto (features 7–9).
3. **Integración live** — smoke opcional `HUB_CLIENT_INTEGRATION=1` contra docker `:8882` (deferido).

---

## Cierre

**APPROVED** para sign-off MVP local. Estado `done` en `feature_list.json` sin commit git (petición usuario 2026-07-14). Opcional: `product-owner` Modo D (DOMAIN) y entrada en `progress/history.md`.
