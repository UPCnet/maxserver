# Implementación — feature 10 `migrate_hub_admin_ui`

**Fecha:** 2026-07-10 (cierre 2026-07-14)  
**Estado:** `done` — review APPROVED, sin commit git

## Entregables max-platform

### hub-api v0.3.0 (`packages/hub-api`)

- `routers/auth.py` — BFF auth:
  - `POST /api/auth/login`
  - `GET /api/auth/me`
  - `POST /api/auth/logout`
  - `POST /api/auth/impersonate`
  - `POST /api/auth/impersonate/exit`
- Paridad `login.py` + `impersonation.py` (token-bypass server-side)
- Tests: `tests/test_auth_login.py` (12) + suite total **26 passed**

### hub-admin v0.1.0 (`packages/hub-admin`)

- SPA Angular 20 standalone
- Core: `AuthService`, guards, `hub-auth.interceptor`, `HubApiClient`, `MaxApiClient`
- Admin root: deployments, domains, hub users, exceptions
- Consola dominio: dashboard + maxUI widget, users, contexts, API tester, exceptions MAX
- Impersonate: ruta `/:domain/impersonate/:username`, UI `.impersonated`, exit navbar
- Tests: **7 passed** (auth service, interceptor, hub-api client, app)
- Build: `dist/hub-admin/browser/`

### Infra

- `deploy/nginx/conf.d/hub-api.conf` — SPA `try_files` + `/maxui/`
- `docker-compose.yml` — volumen hub-admin dist en nginx
- `packages/hub-admin/Dockerfile` — multi-stage build

## Harness maxserver (sin commit git)

- `feature_list.json` → `in_progress`
- `progress/current.md`, este archivo, `manual_010-*.md`

## Verificación automática

```bash
cd max-platform/packages/hub-api && pytest -q   # 26 passed
cd max-platform/packages/hub-admin && npm run build && npm test -- --no-watch --browsers=ChromeHeadless
cd maxserver && ./init.sh                        # OK ratchet
```

## Sesión 2026-07-14 (paritat + UX)

- HEAD `/activities` → `X-totalItems` en hub-admin tester
- Impersonate exit reactivo (`sessionRevision`)
- Quitados selectores idioma ca/es/en
- Modifiers cerrados por defecto; domains name → enlace `/{domain}`
- Switch multi-dominio (outlet keyed + paramMap)

## Cierre

- [x] Smoke manual navegador (sign-off usuario)
- [x] reviewer APPROVED → `progress/review_010-migrate_hub_admin_ui.md`
- [x] `./init.sh` verde
- [ ] commit git — **omitido** por petición usuario
