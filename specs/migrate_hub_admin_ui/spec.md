# Spec — migrate_hub_admin_ui: Consola ULearn HUB (Angular 20)

- **Feature id:** 10
- **Estado del spec:** spec_ready (aprobación implícita usuario 2026-07-10)
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Inventario legacy:** [`../../progress/explore_hub_migration.md`](../../progress/explore_hub_migration.md)
- **Dependencias:** feature **9** (`migrate_hub_api_admin` — hub-api `/api/*`, Mongo `hub`, RBAC Manager); features **5** (max-api, max-auth, nginx), **7** (GridFS avatars), **8** (REST converses — widget opcional)

## 1. Contexto y objetivo

El **ULEarn HUB** legacy (`src/ulearnhub`) sirve dos superficies UI sobre Pyramid + **AngularJS 1.x**:

1. **Admin root** (`/`, módulo `hub`) — deployments, dominios, usuarios hub (rol Manager), excepciones hub → cliente **hub-api** `/api/*`.
2. **Consola por dominio** (`/{domain}/`, módulo `hub.domain`) — dashboard (widget **maxUI**), usuarios MAX, contextos, explorador API, excepciones MAX → cliente **max-api** con headers `X-Oauth-*`.

La **feature 9** entregó el backend hub (`hub-api` REST admin, Mongo, syncacl). El **login HTML** y la **sesión** quedaron explícitamente diferidos a esta feature (véase notas feature 9 y `ulearnhub/views/login.py`).

**Objetivo:** SPA **Angular 20** en `max-platform/packages/hub-admin` que reemplace la UI legacy con paridad funcional MVP en tenants locales **`abacus`** y **`enginyersbcn`**, servida por nginx **`:8882`** (vhost hub), sin tocar `src/ulearnhub` en maxserver.

## 2. Alcance

### Entra (MVP local abacus + enginyersbcn)

- Proyecto Angular 20 `packages/hub-admin` (standalone components, Angular router, i18n ca/es/en mínimo).
- **Login / logout** username+password → Osiris del dominio (vía hub-api BFF) → sesión SPA con token OAuth y metadatos usuario (paridad `login_into_domain` en `login.py`).
- **Admin root** (`/`, `/login`): deployments, dominios CRUD, usuarios hub + roles Manager, excepciones hub — vía `HUBClientService` equivalente (headers `X-Oauth-*` + `X-Oauth-Domain`).
- **Consola dominio** (`/{domain}/`, `/{domain}/login`): dashboard activity stream (**max.ui5.js** embed), listado/búsqueda usuarios, contextos, detalle usuario/contexto con permisos, excepciones MAX.
- **Explorador API** simplificado: ejecutar peticiones REST contra max-api con headers OAuth de sesión (sustituto MVP del legacy `/info/api` — véase RF-18).
- **Impersonate Manager** — paridad `impersonation.py`: Manager impersona usuario MAX vía `token-bypass` (véase RF-29..RF-32).
- Endpoints BFF en **hub-api**: login/sesión + impersonate (`POST /api/auth/login`, `/me`, `/logout`, `/impersonate`, `/impersonate/exit`).
- nginx `hub-api.conf`: estáticos SPA + proxy `/info`, `/api/` → hub-api; CORS ya existente.
- Docker Compose: servicio build `hub-admin` + volumen `dist/` en nginx.
- Tests: unitarios Angular (servicios auth/interceptors) + smoke manual documentado.
- Auditoría **a11y** login + tablas principales (rol `accessibility` post-implementación).

### NO entra (explícito)

- Reescritura completa del explorador API legacy basado en introspección Pyramid `GET /info/api?by_category=1` (no existe en max-api moderno) → MVP usa tester REST + enlace Swagger (RF-18).
- **Deployment status** (`/deployments/:name/status`) — vista legacy vacía; **defer**.
- Formularios LDAP/Mongo component schemas completos (legacy `ComponentSchemas`) → MVP: crear deployment/dominio/usuario hub; componentes avanzados **defer** salvo smoke mínimo.
- **maxUIChat** en dashboard (segunda columna vacía en legacy) → **defer**; solo activity stream en MVP.
- Cutover PRE/PRO, sustitución everdell ulearnhub en producción → ops post-validación local.
- Cambios en **ushare**, **hubclient** (feature 11), **max.ui5.js** fuente (solo consumo build nginx existente).
- Rutas Pyramid legacy (`src/ulearnhub`) — quedan en quarantena; no modificar.

## 3. Requisitos funcionales

### Autenticación y sesión

- **RF-1** — Formulario login con campos **username**, **password** y **domain** (selector en `/login`; dominio fijo legible en `/{domain}/login` como heading o label de solo lectura). **No** usar placeholder como único nombre accesible (mejora respecto legacy `login.pt`).
- **RF-2** — `POST /api/auth/login` (hub-api BFF) acepta `{domain, username, password}`; valida dominio en Mongo `hub.domains`; obtiene token vía `POST {oauth_server}/token` (max-auth, grant `password`, scope `widgetcli`, RN-1).
- **RF-3** — Tras login exitoso, BFF asegura usuario en MAX (`POST /{instance}/people/{username}` con `notifications=true` si no existe) — paridad `get_max_user_data()` en `login.py` líneas 17–33.
- **RF-4** — Respuesta login incluye: `username`, `displayName`, `avatar` URL, `oauth_token`, `max_server_url`, `domain`, `hub_roles[]` (desde `hub.admin_users`, RN-30).
- **RF-5** — Sesión SPA persiste en `sessionStorage` (clave por dominio, p. ej. `hub.session.{domain}`) los campos necesarios para headers `X-Oauth-Username`, `X-Oauth-Token`, `X-Oauth-Domain`, `X-Oauth-Scope: widgetcli` — equivalente a directivas legacy `ng-hub-info` / `ng-max-info` (`master.pt` líneas 278–288).
- **RF-6** — `GET /api/auth/me` devuelve sesión actual si token sigue válido (`checktoken`, cache 60s RN-2); sin sesión → **401**.
- **RF-7** — Logout: `POST /api/auth/logout` + limpieza `sessionStorage`; redirección a login. Paridad `logout` / `domain_logout` (borra solo sesión del dominio actual en consola dominio; root borra todas).
- **RF-8** — Rutas protegidas: sin sesión válida → redirect a `/login` o `/{domain}/login` con `returnUrl` (whitelist de paths internos, sin open redirect). Mensaje error credenciales inválidas con texto visible + `role="alert"`; campos con `aria-invalid` y `aria-describedby`; focus al primer campo en error.

### Impersonate Manager (paridad `impersonation.py`)

- **RF-29** — Solo **Manager** hub (`hub.admin_users`, RN-30) puede impersonar. Acción en detalle/lista usuarios MAX o ruta SPA `/:domain/impersonate/:username` (paridad `GET /{domain}/impersonate/{username}`).
- **RF-30** — `POST /api/auth/impersonate` (BFF) acepta `{domain, username}`; valida Manager; llama `POST {oauth_server}/token-bypass` (max-auth, scope `widgetcli`) — paridad `getTokenFor()` en `impersonation.py`. Obtiene `displayName` + avatar del usuario vía max-api.
- **RF-31** — Sesión guarda sub-objeto `impersonation` en `sessionStorage` por dominio. **Dos identidades** (paridad `master.pt`):
  - **hub-api** (`/api/*`): headers del Manager autenticado (`authenticated_user`).
  - **max-api** + **maxUI** widget: headers del usuario impersonado (`effective_user`: username + token bypass).
- **RF-32** — `POST /api/auth/impersonate/exit` borra `impersonation`; UI muestra estado visual (clase `.impersonated`, sidebar rol «Impersonated», tema distintivo legacy) y enlace «Salir de impersonació» en navbar.

**Seguridad:** `token-bypass` solo desde IPs permitidas (`TOKEN_BYPASS_ALLOWED_IPS`, G-C1). hub-api en Docker debe estar en la allowlist (mismo patrón que max-workers). El BFF **no** expone bypass al browser — solo hub-api llama max-auth server-side.

### Accesibilidad (WCAG 2.2 AA — diseño vinculante)

- **RF-A1** — Login: cada `<input>` con `<label for="…">` visible; `autocomplete="username"` / `current-password`; submit `<button type="submit">`; permitir paste en password (3.3.8).
- **RF-A2** — Layout shell: skip link «Saltar al contingut» → `#main-content`; `<nav aria-label="…">` en sidebar; `<main id="main-content" tabindex="-1">`; `aria-current="page"` en enlace activo.
- **RF-A3** — Focus visible en todos los controles (`:focus-visible`); sin `outline: none` sin alternativa; contraste texto ≥4.5:1 y UI ≥3:1.
- **RF-A4** — Tablas admin y consola: semántica `<table>`, `<caption>` o heading asociado, `<th scope="col|row">`; estados vacío y carga con `aria-live="polite"` o `aria-busy`.
- **RF-A5** — Modales (alta usuario MAX): `<dialog>` o equivalente con `aria-modal="true"`, focus trap, Escape cierra, focus vuelve al disparador.
- **RF-A6** — Navbar: menú dominios con botón `aria-expanded` / `aria-haspopup="menu"`; logout y toggles con nombre accesible; avatar decorativo `alt=""` + nombre usuario visible.
- **RF-A7** — i18n: `<html lang="ca">` por defecto; conmutador ca/es/en actualiza `document.documentElement.lang`.
- **RF-A8** — Targets interactivos ≥24×24 px (o espaciado equivalente).
- **RF-A9** — Errores API: mensaje textual, no solo color; región `aria-live` para alertas dinámicas.
- **RF-A10** — Widget `max.ui5.js` (RF-16): deuda a11y heredada del widget legacy — aceptada en MVP; no bloquea cierre si dashboard es operable por teclado en shell Angular.

### Admin root (módulo `hub` — paridad `hub.js`)

- **RF-9** — Ruta `/` tras login: shell con sidebar (Dashboard, Deployments, Domains, Users, Exceptions) — paridad `hub.js` líneas 32–52.
- **RF-10** — **Deployments**: listado `GET /api/deployments`; detalle `GET /api/deployments/{name}`; alta `POST /api/deployments`; alta componente `POST /api/deployments/{name}/components` (formulario mínimo: type, name, title, params JSON).
- **RF-11** — **Domains**: listado + alta `POST /api/domains`; tabla con name, title, max, oauth URLs.
- **RF-12** — **Hub users**: listado `GET /api/users`; alta `POST /api/users`; toggle rol Manager `PUT/DELETE /api/users/{domain}/{username}/roles/Manager` — requiere Manager hub (RN-31).
- **RF-13** — **Exceptions hub**: listado `GET /api/exceptions`; detalle `GET /api/exceptions/{hash}`; borrar `DELETE` — paridad `ExceptionsController` en `hub.js`.
- **RF-14** — Admin root usa dominio de autenticación (`root_auth_domain` legacy): tras login en `/login`, el `X-Oauth-Domain` de las llamadas `/api/*` es el dominio elegido en el formulario.

### Consola por dominio (módulo `hub.domain` — paridad `hub.domain.js`)

- **RF-15** — Rutas bajo `/{domain}/`: sidebar (Dashboard, Users, Contexts, Api, Exceptions) — paridad `hub.domain.js` líneas 41–60.
- **RF-16** — **Dashboard**: título dominio + `max_server_url`; panel «Activity Stream» con **max.ui5.js** (`maxUI`) usando settings paridad `MainAppController` (`hub.domain.js` líneas 201–214): `oAuthToken`, `maxServerURL`, `username`, `avatarURLpattern`, `language: ca`, `maxTalkURL` → WebSocket max-realtime (`ws://…/{instance}/ws` local). Si hay `impersonation` activa (RF-31), `oAuthToken` y `username` son los del usuario impersonado.
- **RF-17** — **Users MAX**: búsqueda `GET /people?username=…&limit=0`; alta usuario modal; detalle `/{domain}/users/:username` con subscripciones y permisos (read/write/delete/unsubscribe) — clientes max-api paridad `MAXClientService` en `hub.domain.js` líneas 1792–1836.
- **RF-18** — **API explorer (MVP)**: pantalla `/{domain}/api` con (a) selector método GET/POST/PUT/DELETE, (b) path editable (prefill `/people`, `/contexts`, `/activities`), (c) query params opcionales, (d) body JSON para POST/PUT, (e) respuesta JSON formateada + status + tiempo. **No** requiere `GET /info/api` legacy; enlace externo a `max_server_url` Swagger (`/docs` vía nginx 8880). Paridad completa introspección → **defer** (G-2).
- **RF-19** — **Contexts**: listado `GET /contexts?limit=0`; detalle con subscriptores y permisos; alta/baja contexto y suscripciones — paridad `hub.contexts` en `hub.domain.js`.
- **RF-20** — **Exceptions MAX**: `GET /admin/maintenance/exceptions` en max-api (no hub-api); detalle con syntax highlight request/traceback.
- **RF-21** — Navbar: marca «ULearn HUB», dominio activo (`:abacus`), menú «Logged-in domains» si hay varias sesiones en `sessionStorage`, avatar + logout — paridad `master.pt` navbar.
- **RF-22** — i18n: catalán por defecto (`ca`); conmutador es/en en header — paridad `$translateProvider.preferredLanguage('ca')`.

### Infra y nginx

- **RF-23** — Hub UI accesible en `http://localhost:8882/` (nginx `NGINX_HUB_PORT`); `/info` y `/api/` siguen en hub-api sin regresión feature 9.
- **RF-24** — Rutas SPA: `try_files $uri $uri/ /index.html` para `/`, `/login`, `/{domain}`, `/{domain}/**` (excepto paths reservados `/info`, `/api`, `/health`, `/maxui`).
- **RF-25** — Peticiones browser a max-api usan `max_server_url` del dominio (p. ej. `http://localhost:8880/abacus`) con CORS nginx existente (`max-api.conf` snippets).
- **RF-26** — Estáticos widget: `/maxui/` sirve build `max.ui5.js` (volumen docker-compose ya montado) para dashboard RF-16.

### Operación local

- **RF-27** — Smoke **abacus**: login formulario con **usuari LDAP + contrasenya** (paritat legacy `Connector.authenticate` → Osiris del domini); després ver activities, users/contexts, admin; impersonar usuari MAX. El `restricted_user` del ini és Manager hub + token de servei API — **no** és la contrasenya del formulari.
- **RF-28** — Smoke **enginyersbcn**: misma secuencia; verificar aislamiento tenant (sesión y URLs `max_enginyersbcn` / `osiris_enginyersbcn`).

## 4. Diseño propuesto

### Paquete / capas

| Capa | Repo | Rol |
|------|------|-----|
| **hub-admin** | `max-platform/packages/hub-admin` | SPA Angular 20 (admin + consola dominio) |
| **hub-api** (extensión) | `max-platform/packages/hub-api` | BFF auth `/api/auth/*` (feature 9 no incluyó login) |
| **max-api** | existente | REST v3 consola dominio (sin cambios salvo opcional `/info/api` defer) |
| **max-auth** | existente | `POST /{instance}/token`, `checktoken` |
| **nginx** | `deploy/nginx/conf.d/hub-api.conf` | :8882 hub — estáticos + proxy API |
| **Harness** | `maxserver/specs/`, `progress/` | Spec, manual, review |

> Brownfield: `feature_list.json` → `package: hub`; implementación en **max-platform** (patrón features 5–9).

### Integración con código existente

| Componente | Estado actual | Uso feature 10 |
|------------|---------------|----------------|
| `packages/hub-api` v0.2 | `/api/*`, `/info`, auth headers RN-31 | Consumidor principal admin; añadir `routers/auth.py` |
| `packages/hub-api/src/hub_api/auth.py` | `require_authenticated`, `require_manager` | Reutilizar resolución dominio/oauth en login BFF |
| `deploy/nginx/conf.d/hub-api.conf` | Proxy `/` → hub-api (placeholder) | Cambiar `/` a estáticos hub-admin; mantener `/api/`, `/info` |
| `docker-compose.yml` nginx volumes | `max.ui5.js` en `/usr/share/nginx/max-build` | RF-16 widget path `/maxui/` |
| `src/ulearnhub/ulearnhub/views/login.py` | Login Osiris + sesión Pyramid | Referencia paridad; no modificar |
| `src/ulearnhub/ulearnhub/js/hub.js`, `hub.domain.js` | Rutas y clientes AngularJS | Mapa funcional a migrar |
| `config/instances.ini.dev` | `restricted_user` + token por tenant | Credenciales smoke MVP |

### Flujo auth (sustituto sesión Pyramid)

```mermaid
sequenceDiagram
  participant Browser as hub-admin SPA
  participant Nginx as nginx :8882
  participant HubAPI as hub-api
  participant Auth as max-auth
  participant MAX as max-api

  Browser->>Nginx: POST /api/auth/login {domain,user,pass}
  Nginx->>HubAPI: proxy
  HubAPI->>Auth: POST /{domain}/token (password, widgetcli)
  Auth-->>HubAPI: access_token
  HubAPI->>MAX: POST /{domain}/people/{user} (si 404)
  HubAPI-->>Browser: profile + token + max_server_url
  Browser->>Browser: sessionStorage hub.session.{domain}
  Browser->>Nginx: GET /api/domains (X-Oauth-* headers)
  Browser->>Nginx: GET :8880/{domain}/people (X-Oauth-*)
```

**Nota seguridad:** el token OAuth queda accesible al JS del SPA — **misma semántica** que legacy (`ng-hub-info` inyecta token en página). No almacenar en `localStorage` persistente salvo «Remember me» → **defer** (checkbox legacy sin implementar en MVP).

### hub-api — nuevos endpoints auth

```text
POST /api/auth/login
  Body: { "domain": "abacus", "username": "restricted", "password": "..." }
  → 200 { username, displayName, avatar, token, max_server_url, oauth_server_url, domain, hub_roles[] }
  → 401 credenciales inválidas

GET /api/auth/me
  Headers: X-Oauth-* (o cookie futura)
  → 200 sesión | 401

POST /api/auth/logout
  → 204 (stateless; cliente borra sessionStorage)

POST /api/auth/impersonate
  Body: { "domain": "abacus", "username": "student1" }
  Headers: X-Oauth-* del Manager autenticado
  → 200 { username, displayName, avatar, token }  — guardar en session.impersonation
  → 403 si no Manager | 401 si token inválido

POST /api/auth/impersonate/exit
  Body: { "domain": "abacus" }
  → 204
```

Implementación: `hub_api/routers/auth.py`; reutilizar `httpx` + `store.get_domain()` + `roles.load_roles()`.

### Estructura hub-admin (Angular 20)

```text
packages/hub-admin/
  angular.json
  package.json
  Dockerfile                    # multi-stage → dist/
  src/
    app/
      app.config.ts             # routes, provideHttpClient, interceptors
      app.routes.ts
      core/
        auth/
          auth.service.ts       # login, logout, sessionStorage
          auth.guard.ts
          oauth.interceptor.ts  # X-Oauth-* en hub-api y max-api
        hub-api.client.ts       # paridad HUBClientService (hub.js L794-857)
        max-api.client.ts       # paridad MAXClientService (hub.domain.js L1761-1846)
        session.model.ts
      features/
        auth/login/             # LoginComponent (root + domain variants)
        admin/                  # deployments, domains, hub-users, hub-exceptions
        domain/                 # dashboard, users, contexts, api-tester, max-exceptions
      shared/
        layout/                 # shell, sidebar, navbar (paridad hub.sidebar)
        widget/                 # MaxUiWidgetComponent — carga max.ui5.js
    assets/
    environments/
      environment.ts            # hubUrl, defaultLang
```

### Rutas Angular (paridad ui.router legacy)

| Legacy (AngularJS) | Angular 20 | Módulo |
|--------------------|------------|--------|
| `/` + states hub.* | `/`, `/deployments`, `/domains`, `/users`, `/exceptions` | admin |
| `/login` | `/login` | auth |
| `/{domain}/` + hub.domain.* | `/:domain`, `/:domain/users`, `/:domain/contexts`, `/:domain/api`, … | domain |
| `/{domain}/login` | `/:domain/login` | auth |

Orden router: rutas reservadas (`login`, `deployments`, …) **antes** de `/:domain` para no capturar «login» como dominio.

### Comportamiento UI esperado

| Estado | Qué ve el usuario |
|--------|-------------------|
| **Sin sesión** | Formulario login con labels visibles; error con `role="alert"` si falla |
| **Carga admin** | Sidebar + tabla con `aria-busy` o spinner anunciado |
| **Vacío** | Tablas con mensaje textual en región `aria-live="polite"` |
| **Error API** | Alert rojo con `error_description` (403 Manager, 401 token) |
| **Dashboard dominio** | Widget activity stream renderizado; título dominio + URL MAX |
| **Impersonating** | Shell con clase visual distintiva; sidebar muestra usuario impersonado + rol «Impersonated»; max-api/widget usan su token |
| **Éxito login** | Redirect a `/` (admin) o `/{domain}/` (consola dominio) |

### nginx — cambios `hub-api.conf`

```nginx
# Reservados → hub-api (sin cambio)
location = /health { proxy_pass http://hub_api/health; }
location /info { proxy_pass http://hub_api/info; ... }
location /api/ { proxy_pass http://hub_api/api/; ... }

# Widget estático (ya en nginx global o añadir)
location /maxui/ {
    alias /usr/share/nginx/max-build/;
}

# SPA Angular — sustituye proxy_pass http://hub_api en location /
location / {
    root /usr/share/nginx/hub-admin;
    try_files $uri $uri/ /index.html;
}
```

`docker-compose.yml`: volumen `./packages/hub-admin/dist:/usr/share/nginx/hub-admin:ro` en servicio nginx; target build `hub-admin` en CI.

### max.ui5.js embed (dashboard)

1. `MaxUiWidgetComponent` carga scripts `maxui.loader.js` + `maxui.min.js` desde `/maxui/`.
2. Tras `ngAfterViewInit`, invoca `window.maxui({ ... })` con settings RF-16.
3. `maxTalkURL`: sustituir `http`→`ws` en `max_server_url` + `/ws` (legacy L202–203); en local nginx realtime vía `8880` o puerto `8765` según `docs/local-urls.md` — documentar en `environment.ts`.

## 5. Criterios de aceptación

- [ ] RF-1..RF-8: login/logout/sesión vía Osiris/max-auth (LDAP); smoke abacus amb usuari LDAP
- [ ] RF-9..RF-14: admin root operativo (deployments, domains, hub users, exceptions) vía hub-api
- [ ] RF-15..RF-22: consola `/{domain}/` con dashboard maxUI, users, contexts, API tester, exceptions MAX
- [ ] RF-23..RF-26: nginx :8882 sirve SPA + `/api/` + `/info` + `/maxui/` sin regresión feature 9
- [ ] RF-27..RF-28: smoke manual abacus + enginyersbcn documentado en `progress/manual_010-migrate_hub_admin_ui.md`
- [ ] RF-29..RF-32: impersonate Manager (token-bypass server-side) + exit; smoke abacus
- [ ] RF-A1..RF-A10: login, navegación, tablas y modales verificables por teclado + lector de pantalla
- [ ] Tests unitarios hub-admin (auth service, interceptors) + hub-api auth router; `init.sh` verde (ratchet maxserver)

## 6. Plan de tests

| RF | Unit | Verificación navegador |
|----|------|------------------------|
| RF-1..RF-8 | `auth.service.spec.ts`, `hub-api/tests/test_auth_login.py` | Login/logout abacus + enginyersbcn; 401 sin sesión |
| RF-9..RF-14 | `hub-api.client.spec.ts` | CRUD dominio test; toggle Manager |
| RF-15..RF-16 | `max-ui-widget.spec.ts` (mock maxui) | Dashboard muestra activities |
| RF-17..RF-19 | `max-api.client.spec.ts` | Buscar user, listar contexts |
| RF-18 | `api-tester.component.spec.ts` | GET `/people` → 200 JSON |
| RF-20 | — | Listar exceptions MAX |
| RF-23..RF-26 | — | `curl localhost:8882/health`; SPA carga en `/` |
| RF-27..RF-28 | — | Checklist manual amb tenants |

Contract E2E Playwright → **defer** ops; MVP manual + unit.

## 7. Riesgos / preguntas abiertas

- [x] **G-1 — Impersonate incluido en MVP:** paridad `impersonation.py`; BFF server-side `token-bypass`; dual identity hub-api vs max-api (véase RF-29..RF-32). Requisito PRE confirmado por negocio.
- [ ] **G-2 — API explorer /info/api:** max-api no expone `GET /{instance}/info/api`. MVP: tester manual + link Swagger. Port introspección OpenAPI → feature debt max-api o ampliar RF-18 en iteración 2.
- [ ] **G-3 — Remember me:** checkbox legacy sin efecto claro en Pyramid; MVP sin persistencia cross-tab prolongada.
- [ ] **G-4 — Multi-domain sessions:** legacy permite varias sesiones simultáneas (`logged_domains`). MVP: soportar ≥2 dominios en `sessionStorage` para menú navbar; validar enginyersbcn + abacus alternados.
- [ ] **G-5 — Users roles MAX** (`/users/roles`): ruta legacy `users.roles` — **defer** MVP salvo tiempo; pantalla security users opcional.
- [ ] **G-6 — CORS credenciales:** si se migra a cookie httpOnly en iteración 2, coordinar `credentials` + CORS max-api/hub-api.

## 8. Verificación local

```bash
cd max-platform

# 1. Seed hub Mongo (si no hecho en feature 9)
python scripts/seed-hub-mongo.py \
  --defaults ../maxserver/config/templates/ulearnhub_defaults.json \
  --hub-info config/hub-info.json.dev \
  --instances-ini config/instances.ini.dev

# 2. Build hub-admin
cd packages/hub-admin && npm ci && npm run build

# 3. Stack completo
docker compose up -d --build

# 4. UI
open http://localhost:8882/login
# Domain: abacus, User: restricted, Password: <de instances.ini / entorno dev>

# 5. Consola dominio
open http://localhost:8882/abacus/

# 6. Regresión hub-api
curl -s http://localhost:8882/info | jq 'keys' | grep abacus
```

Checklist detallado: crear `progress/manual_010-migrate_hub_admin_ui.md` en implementación.

## 9. Referencias código legacy

| Archivo | Uso |
|---------|-----|
| `src/ulearnhub/ulearnhub/views/login.py` | Flujo login Osiris + sesión dominio |
| `src/ulearnhub/ulearnhub/templates/login.pt` | Formulario login |
| `src/ulearnhub/ulearnhub/templates/root.pt`, `domain.pt` | Shell admin vs dominio |
| `src/ulearnhub/ulearnhub/templates/master.pt` | Layout, ng-hub-info, ng-max-info |
| `src/ulearnhub/ulearnhub/js/hub.js` | Admin root routes + HUBClientService |
| `src/ulearnhub/ulearnhub/js/hub.domain.js` | Consola dominio + MAXClientService |
| `src/ulearnhub/ulearnhub/angular/templates/domain.html` | Dashboard maxUI |
| `src/ulearnhub/ulearnhub/views/impersonation.py` | Impersonate + token-bypass (RF-29..32) |
| `src/ulearnhub/ulearnhub/views/templates.py` | Sesión, effective_user, logged_domains |
| `packages/hub-api/` | Backend admin feature 9 |
| `deploy/nginx/conf.d/hub-api.conf` | nginx hub :8882 |
| `specs/migrate_hub_api_admin/spec.md` | Contrato `/api/*` y auth headers |
