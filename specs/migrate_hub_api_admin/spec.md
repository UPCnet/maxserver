# Spec — migrate_hub_api_admin: Hub REST admin (paridad ulearnhub)

- **Feature id:** 9
- **Estado del spec:** spec_ready
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Inventario legacy:** [`../../progress/explore_hub_migration.md`](../../progress/explore_hub_migration.md)
- **Dependencias:** features 5 (max-api, max-auth, hub `/info` Fase B), 6 (max-workers `process_acl`)

## 1. Contexto y objetivo

El **ULEarn HUB** legacy (`src/ulearnhub`) expone:

1. **`GET /info`** — discovery ushare/móvil (ya en `hub-api` Fase B)
2. **REST admin `/api/*`** — dominios, deployments, usuarios hub (rol Manager), excepciones
3. **Servicios** — `syncacl` / `syncldapgroup` (hoy Rabbit → **max-workers** Redis/Celery)
4. **Auth API** — headers `X-Oauth-*` + `checktoken` contra Osiris del dominio

La **consola por dominio** (activities, users, contexts, API tester) es **cliente max-api** — feature **10** (`migrate_hub_admin_ui`). Esta feature **9** entrega el **backend hub** que la UI y Plone/ops necesitan.

**Objetivo:** `max-platform/packages/hub-api` con paridad REST admin de ulearnhub, persistencia **MongoDB `hub`**, auth reutilizando **max-auth**, y `syncacl` publicando a **Redis** (no Rabbit).

## 2. Alcance

### Entra (MVP local abacus + enginyersbcn)

- Mongo DB `hub` con seed/import desde `ulearnhub_defaults.json` + campos `/info` flat (`hub-info.json.dev`)
- **Todos los endpoints `/api/*` implementados en legacy** (métodos + códigos HTTP + forma JSON)
- Auth API: headers OAuth + validación `POST {oauth}/checktoken` (scope `widgetcli`); rol **`Manager`** por dominio en `hub.admin_users`
- `GET /info` generado desde Mongo (o merge seed JSON + overrides dominio) — **contrato flat prod** (feature 5)
- `POST /api/domains/{domain}/services/syncacl` — descompone ACL y publica eventos a Redis `syncacl:{tenant}` → `max-workers.process_acl` (RN-10)
- Script `scripts/seed-hub-mongo.py` (import defaults + hub-info)
- Tests unitarios por recurso + smoke manual `GET /api/domains/abacus` con usuario Manager
- Docker: `hub-api` con `MONGO_URI`, variables seed; nginx `:8882` proxy `/api/` y `/info`

### NO entra (explícito)

- **UI Angular** (login, dashboard, consola dominio) → feature **10**
- **hubclient** Python → feature **11**
- Rutas HTML Pyramid (`/login`, `/{domain}`, impersonate cookie) → feature **10** (API puede exponer `POST /api/auth/impersonate` si UI lo necesita — defer MVP)
- `syncldapgroup` con LDAP/ulearn communities **completo** en local sin componentes LDAP — **defer** documentado; endpoint puede devolver 501 o stub si no hay `ldapserver` en deployment
- Rutas legacy **sin view** (`api_deployment_component` GET, `api_domain_services`) → **501** con mensaje o implementación mínima documentada
- Cutover PRE/PRO ZODB export everdell → ops (script import preparado, ejecución defer)
- Reescritura `max.ui5.js` / ushare

## 3. Requisitos funcionales

### Persistencia y seed

- **RF-1** — Base Mongo `hub` con colecciones: `globals`, `domains`, `deployments`, `components`, `admin_users`.
- **RF-2** — `scripts/seed-hub-mongo.py --defaults path --hub-info path` importa `ulearnhub_defaults.json` + enriquece dominios con `max_server_url`, `plone_server_url`, `plone_catalog_path` desde `hub-info.json`.
- **RF-3** — Idempotencia seed: re-ejecutar no duplica; actualiza títulos/URLs si cambian.

### `/info` (ushare)

- **RF-4** — `GET /info` retorna JSON **flat** (globals + claves dominio en raíz) igual que prod/hub-api Fase B; 12 dominios activos PRO / subset local (abacus, enginyersbcn, …).
- **RF-5** — Dominios obsoletos (`upc-test`, `upc`, `upcnet`, `ithinkupc`) **no** aparecen.

### Auth API (admin REST)

- **RF-6** — Peticiones `/api/*` exigen headers: `X-Oauth-Username`, `X-Oauth-Token`, `X-Oauth-Domain`, `X-Oauth-Scope` (default `widgetcli` si ausente).
- **RF-7** — Valida token vía `POST {oauth_server}/checktoken` del dominio (resolver `oauth_server` desde `max_server_url` + `GET /info` max-api o campo cacheado en `hub.domains`).
- **RF-8** — Tras token válido, carga roles desde `hub.admin_users` donde `domain` + `username` coinciden; principal `Manager` habilita permisos admin.
- **RF-9** — Sin token válido → **401**; token válido sin rol Manager en mutaciones → **403**; dominio no registrado → **401** (paridad legacy).

### Domains

- **RF-10** — `GET /api/domains` → lista `[{name, title, max, oauth}, …]` (paridad `domain.as_dict()`).
- **RF-11** — `POST /api/domains` body `{name, title}` → **201** + entidad; duplicado → error o 409 documentado.
- **RF-12** — `GET /api/domains/{domain}` → entidad; inexistente → **404**.
- **RF-13** — `POST /api/domains/{domain}/components` body `{component_id: "deployment/type:name"}` asigna componente al dominio → **201**; **corregir bug legacy** que hardcodea `deployments['test']` — usar `deployment` del `component_id`.

### Hub admin users (RBAC — no confundir con MAX `/people`)

- **RF-14** — `GET /api/users` → `[{username, domain, roles}, …]`.
- **RF-15** — `POST /api/users` body `{username, domain, roles?}` → **201**.
- **RF-16** — `PUT /api/users/{domain}/{username}/roles/{role}` → **201** si nuevo, **200** si ya existe.
- **RF-17** — `DELETE /api/users/{domain}/{username}/roles/{role}` → **204**.

### Deployments y components

- **RF-18** — `GET /api/deployments` → lista deployments con `components[]` anidados (paridad `deployment.as_dict()`).
- **RF-19** — `POST /api/deployments` `{name, title}` → **201** o **200** si existe (legacy).
- **RF-20** — `GET /api/deployments/{deployment}` → detalle.
- **RF-21** — `POST /api/deployments/{deployment}/components` `{component, name, title, params, parent?}` → **201**.
- **RF-22** — `GET /api/components` → catálogo tipos (`maxcluster`, `maxserver`, `oauthserver`, `ldapserver`, `mongodbcluster`, …) con metadata `aggregable` (paridad `get_component`).

### Servicios

- **RF-23** — `POST /api/domains/{domain}/services/syncacl` — acepta body legacy (§services.py `SyncACL`); expande grupos LDAP si componente `ldapserver` configurado; genera tareas mínimas subscribe/unsubscribe/grant/revoke por usuario; publica a Redis `syncacl:{domain}` en formato compatible con `max_workers.tasks.syncacl.process_acl` (vía `normalize_message` / maxcarrot).
- **RF-24** — Sin RabbitMQ — **ninguna** dependencia AMQP en hub-api.
- **RF-25** — `POST /api/deployments/{deployment}/components/{component}/services/{service}` — `syncldapgroup` **defer MVP local** → **501** con mensaje o implementación reducida si hay LDAP en seed.

### Exceptions (hub tracebacks en disco)

- **RF-26** — `GET /api/exceptions` → `[{id, date}, …]` desde carpeta configurable `HUB_EXCEPTIONS_DIR`.
- **RF-27** — `GET /api/exceptions/{hash}` → `{date, request, traceback}`; **404** si no existe.
- **RF-28** — `DELETE /api/exceptions/{hash}` → **204**.

### Operación local

- **RF-29** — Seed local: Manager per domini = `restricted_user` de `config/instances.ini` (paridad legacy `ulearnhub_defaults.json`: `restricted`, `srv_ushare` en medichem, `intranet` en aspb, etc.).
- **RF-30** — Smoke: con token OAuth Manager, `GET /api/domains/abacus` → **200** con `max` y `oauth` URLs apuntando a Docker local.

## 4. Diseño propuesto

### Paquete / capas

| Capa | Repo | Rol |
|------|------|-----|
| **hub-api** | `max-platform/packages/hub-api` | FastAPI: `/info`, `/api/*`, auth, Mongo |
| **max-auth** | existente | `checktoken` por instancia |
| **max-workers** | existente | `process_acl` consumer Redis |
| **Scripts** | `max-platform/scripts/seed-hub-mongo.py` | Import ZODB JSON → Mongo |
| **Infra** | `docker-compose.yml`, nginx `hub-api.conf` | Puerto 8090 / 8882 |
| **Harness** | `maxserver/specs/`, `progress/` | Spec, manual, review |

> Brownfield: `feature_list.json` → `package: hub`; implementación en **max-platform** (patrón features 5–8).

### Modelo Mongo `hub`

```text
hub.globals          { _id: "config", default_maxserver_url, default_app_version }
hub.domains          { _id: name, title, max_server_url, plone_server_url, plone_catalog_path,
                       styles?, component_refs: [{deployment, type, name}], oauth_server_url? }
hub.deployments      { _id: name, title }
hub.components       { _id: "{deployment}/{type}:{name}", deployment, type, name, title, config, parent? }
hub.admin_users      { domain, username, roles: ["Manager"] }  — índice único (domain, username)
```

`GET /info` = proyección: `globals` + por cada dominio activo los campos ushare (sin wrapper `domains{}` nested del código legacy `info.py`).

### Resolución `max` / `oauth` en dominio

Paridad legacy `Domain.max_server` / `oauth_server`:

1. Si dominio tiene componente `maxserver` en `component_refs` → `config.url` (o `max_server_url` denormalizado en seed).
2. `oauth_server` = cache en documento o `GET {max_server}/info` → campo `max.oauth_server` (TTL cache en memoria 5 min dev).

Local seed: URLs directas `http://localhost:8000/{instance}` y `http://localhost:8080/{instance}` sin component graph completo (MVP).

### Auth — módulo `hub_api/auth.py`

```python
# Dependencia FastAPI:
# - Lee X-Oauth-* headers
# - Resuelve domain document
# - checktoken httpx async → max-auth
# - Carga admin_users roles
# - require_manager() para mutaciones
```

Reutilizar patrón `max-api` `require_oauth` donde aplique; **no** duplicar lógica JWT — solo proxy checktoken.

### syncacl → Redis

```text
POST /api/domains/{domain}/services/syncacl
  → hub_api/services/syncacl.py (port lógica ulearnhub/models/services.py SyncACL)
  → por cada usuario final: PUBLISH redis syncacl:{domain}  JSON event
  → max-workers redis_listener → process_acl.delay(domain, payload)
```

Formato evento: compatible con tests `max-workers/tests/test_syncacl_task.py` (`data.context`, `data.tasks`, `user.username`).

LDAP expansion: si no hay `ldapserver` en deployment del dominio, MVP acepta solo `acl.users` (sin grupos) para smoke local.

### Estructura código hub-api

```text
packages/hub-api/src/hub_api/
  main.py              # routers
  config.py            # MONGO_URI, HUB_EXCEPTIONS_DIR, HUB_INFO_SEED fallback
  db.py                # MongoClient singleton
  auth.py              # OAuth headers + Manager RBAC
  seed.py              # get_info() desde Mongo o JSON fallback
  models/              # Pydantic + repositories
  routers/
    info.py
    domains.py
    users.py
    deployments.py
    components.py
    exceptions.py
    services.py
  services/
    syncacl.py         # ACL decomposition + redis publish
```

### Config local (`.env` / compose)

```env
HUB_MONGO_URI=mongodb://mongo:27017/hub
HUB_EXCEPTIONS_DIR=/tmp/hub_exceptions
HUB_INFO_SEED=/config/hub-info.json.dev   # fallback si Mongo vacío
REDIS_URL=redis://redis:6379/0
```

### nginx

`deploy/nginx/conf.d/hub-api.conf`:

- `location /info` → hub-api (ya existe)
- `location /api/` → hub-api
- `location /health` → hub-api
- UI estática → feature 10

## 5. Contrato API — tabla rutas (paridad legacy)

| Método | Path | Permiso legacy | RF |
|--------|------|----------------|-----|
| GET | `/api/domains` | Manager list_domains | RF-10 |
| POST | `/api/domains` | Manager add_domain | RF-11 |
| GET | `/api/domains/{domain}` | Manager view_domain | RF-12 |
| POST | `/api/domains/{domain}/components` | Manager assign_component | RF-13 |
| POST | `/api/domains/{domain}/services/{service}` | Authenticated execute_service | RF-23 |
| GET | `/api/users` | Manager list_users | RF-14 |
| POST | `/api/users` | Manager set_role | RF-15 |
| PUT | `/api/users/{d}/{u}/roles/{role}` | Manager set_role | RF-16 |
| DELETE | `/api/users/{d}/{u}/roles/{role}` | Manager set_role | RF-17 |
| GET | `/api/deployments` | Manager | RF-18 |
| POST | `/api/deployments` | Manager | RF-19 |
| GET | `/api/deployments/{dep}` | Manager | RF-20 |
| POST | `/api/deployments/{dep}/components` | Manager | RF-21 |
| POST | `/api/deployments/{dep}/components/{comp}/services/{svc}` | Authenticated | RF-25 |
| GET | `/api/components` | Manager | RF-22 |
| GET | `/api/exceptions` | Manager | RF-26 |
| GET | `/api/exceptions/{hash}` | Manager | RF-28 |
| DELETE | `/api/exceptions/{hash}` | Manager | RF-28 |
| GET | `/info` | público | RF-4 |

Envelope JSON: mantener compatibilidad con clientes que esperan respuesta directa (legacy `JSONResourceEntity`); documentar si se usa wrapper `{data: ...}` — **preferir cuerpo plano** como legacy para AngularJS hub client.

## 6. Mapa tests legacy → nuevos

| Legacy test module | RF | Estrategia |
|--------------------|-----|------------|
| `ulearnhub/tests/test_domains.py` | RF-10..13 | pytest hub-api + mongomock/mongo testcontainer |
| `ulearnhub/tests/test_deployments.py` | RF-18..21 | pytest |
| `ulearnhub/tests/test_login.py` | — | feature 10 (cookie) |
| `ulearnhub/tests/test_sync_acl.py` | RF-23 | pytest + redis mock + assert publish |
| Port OAuth headers helper | RF-6..9 | fixture `oauth_headers(domain, user, token)` |

Contract: ampliar `tests/contract/v3/test_phase_b_hub.py` → golden `/info`; nuevo `test_hub_api_admin.py` para domains/users.

## 7. Dependencias

| Feature | Relación |
|---------|----------|
| **5 migrate_apps** | `/info` Fase B base; este spec extiende hub-api |
| **6 migrate_workers** | Consumer `process_acl` — RF-23 debe publicar formato compatible |
| **10 migrate_hub_admin_ui** | Consumidor principal de `/api/*` + max-api |
| **11 migrate_hubclient** | Solo `/info` — beneficia de RF-4 Mongo |
| **3 migrate_mongo** | Import prod seed defer ops |

## 8. Riesgos / preguntas abiertas

- [x] **G-1 — Manager hub = `restricted_user`:** seed des de `instances.ini` (paritat `ulearnhub_defaults.json`); login consola amb el mateix token que workers/widget.
- [ ] **G-2 — `/info` nested vs flat:** implementación **flat** (prod); actualizar `hubclient` feature 11 si usa `domains{}` nested.
- [ ] **G-3 — Bug assign_component `deployments['test']`:** corregir en RF-13 (no replicar bug).
- [ ] **G-4 — LDAP syncldapgroup local:** defer RF-25; documentar en manual.
- [ ] **G-5 — Prod ZODB export:** script import listo; datos reales ops everdell.

## 9. Verificación local

```bash
cd max-platform

# 1. Seed Mongo hub (Manager = restricted_user per domini des de instances.ini)
python scripts/seed-hub-mongo.py \
  --defaults ../maxserver/config/templates/ulearnhub_defaults.json \
  --hub-info config/hub-info.json.dev \
  --instances-ini config/instances.ini.dev

# 2. Levantar stack
docker compose up -d mongo redis hub-api max-auth max-workers

# 3. Token OAuth — restricted_user + restricted_user_token de [abacus] a instances.ini.dev
#    (mateix usuari que login legacy hub i que max-workers)
TOKEN="<restricted_user_token de [abacus]>"

# 4. Smoke hub API
curl -s http://localhost:8090/api/domains/abacus \
  -H "X-Oauth-Username: restricted" \
  -H "X-Oauth-Token: $TOKEN" \
  -H "X-Oauth-Domain: abacus" \
  -H "X-Oauth-Scope: widgetcli"

# Esperado: 200, JSON con name, title, max, oauth
```

Checklist manual: `progress/manual_009-migrate_hub_api_admin.md` (crear en implementación).

## 10. Referencias código legacy

| Archivo | Uso |
|---------|-----|
| `src/ulearnhub/ulearnhub/rest/api/*.py` | Paridad endpoints |
| `src/ulearnhub/ulearnhub/security/authentication.py` | Auth headers + checktoken |
| `src/ulearnhub/ulearnhub/models/domains.py` | `as_dict()`, ACL |
| `src/ulearnhub/ulearnhub/models/services.py` | SyncACL body + lógica |
| `config/templates/ulearnhub_defaults.json` | Seed dev |
| `packages/hub-api/src/hub_api/` | Código actual Fase B |
| `packages/max-workers/.../syncacl.py` | Formato evento Redis |
