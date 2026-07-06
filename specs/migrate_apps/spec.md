# Spec — 5-migrate_apps: Desplegament stack nou (max-api, max-auth, hub-api)

- **Feature id:** 5
- **Estado del spec:** draft
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Dependencias:** feature 3 (Mongo restore), feature 4 (realtime URL nginx)

## 1. Contexto y objetivo

La renovación sustituye el stack legacy everdell (**Pyramid MAX + Osiris + ulearnhub**) por **max-api (FastAPI)**, **max-auth (adapter Osiris)** y **hub-api (FastAPI + Angular 20)**, manteniendo **contrato REST v3** y URLs públicas para ushare, widget y Plone.

Este spec define despliegue PRE (validación pre-PRO), nginx, migración Hub `/info`, contract tests v3 y smoke pre-cutover.

> **Entorn de proves:** [https://hubpre.upc.edu/info](https://hubpre.upc.edu/info) — veure [`../PROJECT.md`](../PROJECT.md) §6.3. No totes les instàncies prod existeixen a PRE; tenants disponibles: `abacus`, `enginyersbcn`, `miranza`, `provital`, `xaradpd`, `unite`.

## 2. Alcance

**Entra:**
- Topología servicios objetivo (Docker Compose / K8s — decisión ops)
- Nginx: preservar `max.upcnet.es`, `oauth.upcnet.es`, `hub.ulearn.upcnet.es` y paths `/{instance}/`
- max-auth: `/token`, `/checktoken`, `/revoke` compatible Osiris
- hub-api: `GET /info` con 12 dominios activos
- Contract tests v3 contra referencia `max.beta.upcnet.es`
- Smoke OAuth + `/info` + widget embed
- Plan JWT secret / re-login (RN-13, RN-17)

**NO entra (explícito):**
- Implementación WebSocket gateway (feature 4)
- Workers Celery (feature 6)
- mongodump/restore (feature 3)
- Reescritura max.ui5.js / ushare
- Cambio password grant → PKCE (fase posterior)

## 3. Legacy — despliegue actual

### Producción (everdell)

| Servicio | Buildout | Config | Puerto patrón |
|----------|----------|--------|---------------|
| MAX API | `max-only.cfg` | `config/max.ini` | `100{port_index}` |
| Osiris | `osiris-only.cfg` | `config/osiris.ini` | `120{port_index}` |
| ulearnhub | `ulearnhub-only.cfg` | `config/ulearnhub.ini` | `16000` |
| nginx | `nginx-max-only.cfg` | `config/nginx.conf` | 443 |

Runtime: **supervisord + chaussette/gevent** (`config/templates/supervisor/`).

### Dev local (`customizeme.cfg` + `devel-new.cfg`)

| Servicio | Host | Puerto |
|----------|------|--------|
| MAX | max.local | 6543 |
| Osiris | oauth.local | 6545 |
| Hub | hub.local | 6546 |
| nginx | — | 80 |

### Nginx — reglas path (preservar)

| Path | Backend | Cliente |
|------|---------|---------|
| `/{instance}/people\|contexts\|activities\|conversations\|messages\|info` | MAX | REST v3 |
| `/{instance}/stomp` o `/ws` | Web-STOMP / gateway | Widget xat |
| `/{instance}/…` (no API) | ulearnhub | Hub UI + embed |
| `oauth…/{instance}/token`, `/checktoken` | Osiris | OAuth |
| `/maxui/` | ulearnhub static | max.ui5.js |

Templates: `config/templates/nginx/max-server.conf.template`, `osiris-server.conf.template`, `ulearnhub-server.conf.template`.

## 4. Objetivo — stack nou

```mermaid
flowchart TB
  subgraph nginx [nginx — mateixos vhosts]
    N[max.upcnet.es]
    O[oauth.upcnet.es]
    H[hub.ulearn.upcnet.es]
  end
  subgraph apps [Stack nou Py3.12]
    API[max-api FastAPI]
    AUTH[max-auth]
    HUB[hub-api]
  end
  subgraph data [Dades]
    M[(Mongo max_* + osiris_* + hub_*)]
    R[(Redis)]
  end
  N --> API
  O --> AUTH
  H --> HUB
  API --> M
  AUTH --> M
  HUB --> M
  API --> R
```

| Legacy | Target | Persistencia |
|--------|--------|--------------|
| MAX Pyramid | max-api | Mongo `max_{tenant}` |
| Osiris | max-auth | Mongo `osiris_{tenant}` |
| ulearnhub ZODB + JSON | hub-api | Mongo `hub` + seed JSON |
| supervisord buildout | Docker Compose / K8s | — |

## 5. Hub `/info` — seed migración

### Dominios activos (12) — incluir

`demoupcnet`, `unite`, `medichem`, `nanomol`, `abacus`, `generali`, `provital`, `blanquerna`, `aspb`, `enginyersbcn`, `evca`, `apdcat`

### Dominios obsoletos — excluir

`upc-test`, `upc`, `upcnet`, `ithinkupc`

### Campos obligatorios por dominio (ushare)

| Campo | Obligatorio |
|-------|-------------|
| `max_server_url` | sí |
| `plone_server_url` | sí (mayoría) |
| `plone_catalog_path` | sí (mayoría) |
| `styles` | opcional |

Globals: `default_maxserver_url`, `default_app_version`.

**Caso especial:** `evca` y `apdcat` comparten `max_server_url` (`…/apdcat`) con `plone_catalog_path` distinto.

### Procedimiento seed

1. Exportar `ulearnhub_defaults.json` de everdell (ZODB `Data.fs` o fichero ops)
2. Diff contra [hub.ulearn.upcnet.es/info](https://hub.ulearn.upcnet.es/info) (referencia prod)
3. Filtrar 4 dominios obsoletos
4. Importar a hub-api Mongo / config seed
5. Contract test JSON schema vs snapshot prod

Legacy chain: `config/templates/ulearnhub_defaults.json` → buildout → ZODB (dev stub ≠ prod).

## 6. OAuth — max-auth contracte

### Endpoints obligatorios (paridad Osiris)

| Endpoint | Método | Notas |
|----------|--------|-------|
| `/token` | POST | password grant; scope `widgetcli` (RN-1) |
| `/checktoken` | POST | Headers `X-Oauth-Token`, `X-Oauth-Username`, `X-Oauth-Scope` |
| `/revoke` | POST | Revocación usuarios normales (RN-13) |
| `/token-bypass` | POST | Solo IPs `bypass_ips` — firewalled (seguridad) |

### Config keys per tenant (des de `osiris.ini.template`)

| Key | Fuente | Prod típico |
|-----|--------|-------------|
| `osiris.jwt.secret` | `[osiris-config] secret` | Por instancia — **preservar o plan re-login** |
| `osiris.jwt.expiry` | `[osiris-config] expiry` | `0` (sin TTL — RN-17) |
| `osiris.jwt.algorithm` | `[osiris-config] algorithm` | `HS256` |
| `osiris.store.db` | — | `osiris_{tenant}` |

MAX legacy wiring (`max.ini.template`):

```ini
max.oauth_server = ${urls:oauth}
max.oauth_check_endpoint = ${urls:oauth}/checktoken
cache.oauth_token.expire = 60
```

max-auth debe replicar semántica; max-api mantiene cache 60s.

### Service accounts (RN-14)

Usuarios `restricted_user` por tenant (`config/instances.ini` en chandler): tokens **no revocables**. max-auth debe identificarlos y rechazar `/revoke` para ellos.

## 7. Requisitos funcionales

- **RF-1** — Manifiesto deploy: servicios, puertos, env vars, health checks (`/health` o equivalente).
- **RF-2** — Nginx staging replica reglas §3; TLS y CORS OAuth headers (`cors-headers.conf.template`).
- **RF-3** — max-auth paridad `/token`, `/checktoken`, `/revoke` + scope `widgetcli`.
- **RF-4** — hub-api `GET /info` con exactamente 12 dominios activos; schema contract test vs prod.
- **RF-5** — max-api: contract test suite v3 (subset representativo de `max.beta.upcnet.es` docs) en CI.
- **RF-6** — Documentar estrategia JWT: preservar `osiris.jwt.secret` post-restore Mongo **o** plan re-login masivo + impacto service accounts.
- **RF-7** — Smoke script staging: OAuth + Hub `/info` + MAX `/info` + widget embed timeline REST.
- **RF-8** — Rollback: revertir nginx/DNS a everdell legacy; Mongo intacto.
- **RF-9** — `./init.sh` ratchet verde (repo buildout no regresiona).

## 8. Contract tests v3

### Enfoque (strangler)

1. Capturar requests/responses golden de prod/staging legacy (tenant pilot `demoupcnet`)
2. Ejecutar mismos requests contra stack nuevo
3. Diff estructural JSON (tolerancias: fechas, ObjectIds dinámicos en writes)

### Rutas mínimas contract test

| Área | Rutas |
|------|-------|
| Info | `GET /info` |
| Users | `GET /people/{user}`, `POST /people` |
| Contexts | `GET /contexts`, subscriptions |
| Activities | `GET /people/{user}/activities`, `POST`, likes, comments |
| Conversations | `GET /people/{user}/conversations` |
| Tokens push | `POST /tokens` |

Ubicación propuesta: `tests/contract/v3/` + CI job en `.github/workflows/ci.yml`.

## 9. Smoke PRE (checklist — abans de PRO)

Entorn: [hubpre.upc.edu/info](https://hubpre.upc.edu/info). Tenant pilot recomanat: **`unite`** (paritat prod); alternativa: `abacus`.

```bash
# A) Hub info PRE
curl -s https://hubpre.upc.edu/info | jq 'keys | length'  # → 6 dominis + globals

# B) MAX info
curl -s https://maxpre.upc.edu/unite/info | jq .max.oauth_server

# C) OAuth
TOKEN=$(curl -s -X POST …/oauthpre.upc.edu/unite/token …)
curl -s -X POST …/oauthpre.upc.edu/unite/checktoken -H "X-Oauth-Token: $TOKEN" …

# D) API autenticada
curl -s …/maxpre.upc.edu/unite/people/{user}/activities -H "X-Oauth-Token: …"

# E) Widget embed manual
# Hub dashboard PRE → timeline carga sin error JS (disableConversations=true OK)
```

Repetir smoke per als 6 tenants §6.3 PROJECT.md abans de cutover PRO.

Documentar en `docs/migrate-apps-dryrun-checklist.md`.

## 10. Secuencia cutover apps

1. Desplegar max-api + max-auth + hub-api a PRE (hubpre / maxpre / oauthpre)
2. Apuntar Mongo restore feature 3 (tenants §6.3 PROJECT.md)
3. Seed hub `/info` §5 (6 dominis PRE; prod 12 dominis al cutover PRO)
4. Contract tests + smoke §9 verdes a PRE
5. **Aprovació PRE OK** → cutover DNS PRO (strangler: un tenant pilot primer, p.ex. `unite`)
6. Monitorizar 7 días → resto tenants PRO
7. Rollback §RF-8 si smoke falla

## 11. Criterios de aceptación

- [ ] `specs/migrate_apps/spec.md` complet
- [ ] Smoke OAuth + API `/info` + widget embed en staging documentado
- [ ] Hub `/info` seed 12 dominios activos (sin obsoletos)
- [ ] JWT secret o plan re-login documentado (§6)
- [ ] Contract tests v3 en CI
- [ ] `./init.sh` verd

## 12. Riesgos / preguntas abiertas

- [ ] **Hub ZODB → Mongo:** modelo datos hub-api (dominios, deployments, users admin)
- [ ] **Multi-tenant nginx:** un proceso max-api multi-tenant vs 12 pods — decisión arquitectura
- [ ] **LDAP/GICAR:** max-auth adapter IdP — fuera MVP o paridad mínima Osiris
- [ ] **Orden cutover:** apps antes o después gateway (feature 4) — recomendación: API+auth antes, gateway después
- [ ] **Prod JSON hub:** no está completo en git — ops debe exportar everdell

## 13. Referencias

- `config/templates/max.ini.template`, `osiris.ini.template`, `ulearnhub.ini.template`
- `specs/PROJECT.md` §6.1–6.2, §7–10
- `docs/decision-maxserver-renovacio.html`
- `progress/explore_max_osiris.md`, `explore_ui_clients.md`, `explore_buildout_infra.md`
