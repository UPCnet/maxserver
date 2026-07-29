# Discovery — migración ulearnhub + hubclient → max-platform

**Fecha:** 2026-07-10  
**Origen:** `src/ulearnhub`, `src/hubclient` (maxserver legacy)  
**Destino:** `max-platform/packages/hub-api` + UI nueva (`hub-admin` o `packages/hub-admin`)

## Qué teníamos (legacy)

### ulearnhub — 24 rutas Pyramid

| Grupo | Rutas | Rol |
|-------|-------|-----|
| **Público** | `GET /info` | Discovery ushare/móvil (dominios → URLs MAX/Plone) |
| **Auth UI** | `/login`, `/logout`, `/{domain}/login`, impersonate | Cookie + OAuth Osiris |
| **Admin REST** | `/api/domains`, `/api/users`, `/api/deployments`, `/api/components`, `/api/exceptions` | RBAC Manager (`X-Oauth-*` headers) |
| **Servicios** | `POST .../services/syncacl`, `syncldapgroup` | Encola sync ACL → Rabbit (hoy: max-workers Redis) |
| **UI shell** | `/`, `/{domain}` | AngularJS 1.x: admin root + consola por dominio |

### Consola por dominio (`hub.domain`)

**No son APIs del hub** — son cliente de **max-api**:

- Dashboard → widget `maxUI` (activities)
- Users → `GET /people`, `/admin/security/users`
- Contexts → `GET /contexts`
- Api → explorador REST MAX (`/info/api`)
- Exceptions → `GET /admin/maintenance/exceptions`

### hubclient

Cliente Python fino sobre `maxclient`: añade `X-Oauth-Domain`, resuelve `max_server` vía `GET {hub}/info`. Usado por `maxscripts`. **Migrar** a apuntar al nuevo `hub-api` (mismo contrato `/info`).

## Qué hay hoy en max-platform (Fase B)

| Hecho | Falta |
|-------|-------|
| `GET /info` (JSON seed) | Mongo `hub` DB |
| `GET /health` | Todos los `/api/*` admin |
| Tests contract `/info` | Auth (cookie + OAuth headers) |
| Docker `:8090`, nginx `:8882` | UI Angular (root + domain) |
| | Login, impersonate, RBAC Manager |
| | `syncacl` → max-workers (no Rabbit) |
| | Import seed desde `ulearnhub_defaults.json` / ZODB export |

## Features harness (9 → 11)

Ver `feature_list.json` y `specs/PROJECT.md` §9.

1. **Feature 9** `migrate_hub_api_admin` — REST admin + Mongo + auth + servicios
2. **Feature 10** `migrate_hub_admin_ui` — UI Angular 20 (admin root + consola dominio)
3. **Feature 11** `migrate_hubclient` — librería Python paridad `hubclient` → nuevo hub

## Orden recomendado

```
9 (hub-api admin REST) → 10 (UI) → 11 (hubclient scripts)
```

La UI dominio depende de max-api (ya OK local) + hub-api admin (feature 9) para `GET /api/domains/{domain}` y login.

## Inventario rutas legacy (referencia)

```
api_exceptions, api_exception
api_deployments, api_deployment, api_deployment_components, api_deployment_component (sin view),
  api_deployment_component_service, api_components
api_domains, api_domain, api_domain_components, api_domain_services (sin view), api_domain_service
api_users, api_user_role
root, login, logout, info, domain, domain_login, domain_logout, domain_impersonate, domain_impersonate_exit
```

## Nota feature 5

`migrate_apps_plan` cerró MVP con **solo** `GET /info` (ushare). El spec mencionaba hub-api + Angular 20 completo; el admin quedó **explícitamente diferido** a features 9–11.
