# Implementación — feature 11 `migrate_hubclient`

**Fecha:** 2026-07-14  
**Estado:** `done` (sign-off usuario 2026-07-14, sin commit git)

## Entregables max-platform

### hub-client v0.1.0 (`packages/hub-client`)

- `hub_client/info.py` — `get_hub_info`, `get_max_info`, `get_max_url_from_hub_domain`
  - Contrato **flat** (hub-api) + **nested** legacy (`domains{}`)
  - Fallback `default_maxserver_url/{domain}`
- `hub_client/client.py` — `HubClient`, `MaxClient.from_hub_domain`
  - `OAuth2AuthHeaders()` con `X-Oauth-Domain`
- Tests: `tests/test_info.py`, `tests/test_client.py` (unit + marker `integration`)
- Docs: `docs/hub-client.md`

## Verificación

```bash
cd max-platform/packages/hub-client && pip install -e ".[dev]" && pytest -q
cd maxserver && ./init.sh
```

## Cobertura RF

| RF | Test |
|----|------|
| RF-1 | `test_get_max_url_flat_abacus` |
| RF-2 | `test_get_max_url_missing_domain_raises` |
| RF-3 | `test_hub_client_max_server_lazy` |
| RF-4 | `test_hub_client_oauth2_headers_include_domain` |
| RF-5 | `test_hub_client_oauth_server_from_max_info` |
| RF-6 | `test_get_max_url_nested_legacy` |

## Review

**Veredicto:** APPROVED — [progress/review_011-migrate_hubclient.md](./review_011-migrate_hubclient.md) (2026-07-14, sign-off sin commit)

## Cierre

- [x] product-owner (code) — `progress/po_code_011-migrate_hubclient.md`
- [x] guard (code) — `progress/guard_code_011-migrate_hubclient.md`
- [x] reviewer APPROVED — `progress/review_011-migrate_hubclient.md`
- [x] `feature_list.json` → `done` (sin commit git)
- [x] Manual — `progress/manual_011-migrate_hubclient.md`
- [ ] Smoke integration opcional `HUB_CLIENT_INTEGRATION=1` (deferido)
