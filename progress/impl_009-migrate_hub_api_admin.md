# Implementació — feature 9 migrate_hub_api_admin

**Data:** 2026-07-10  
**Paquet:** `max-platform/packages/hub-api` v0.2.0

## Entregat

### Persistència Mongo `hub`
- Col·leccions: `globals`, `domains`, `deployments`, `components`, `admin_users`
- `HubStore` amb seed idempotent des de `ulearnhub_defaults.json` + `hub-info.json`

### REST `/api/*` (paritat ulearnhub)
| Recurs | Endpoints |
|--------|-----------|
| Domains | `GET/POST /api/domains`, `GET /api/domains/{d}`, `POST .../components` |
| Users | `GET/POST /api/users`, `PUT/DELETE .../roles/{role}` |
| Deployments | `GET/POST /api/deployments`, `GET /api/deployments/{d}`, `POST .../components` |
| Components | `GET /api/components` (catàleg tipus) |
| Services | `POST /api/domains/{d}/services/syncacl`; `syncldapgroup` → **501** |
| Exceptions | `GET/DELETE /api/exceptions`, `GET /api/exceptions/{hash}` |

### Auth
- Headers `X-Oauth-*` + `checktoken` contra `oauth_server_url` del domini
- Rol **Manager** des de `hub.admin_users` (+ headers)
- `SKIP_TOKEN_CHECK=true` per tests/dev

### `/info`
- Projecció Mongo si hi ha dominis; fallback JSON `HUB_INFO_PATH`
- Dominis obsolets filtrats (`upc-test`, `upc`, `upcnet`, `ithinkupc`)

### syncacl → Redis
- `POST .../services/syncacl` publica a `syncacl:{domain}` format compatible `process_acl`
- MVP: subscribe+grant per usuari ACL; grups LDAP defer sense `ldapserver`

### Scripts / infra
- `scripts/seed-hub-mongo.py` — import defaults + **Manager = `restricted_user`** per domini des de `instances.ini`
- `docker-compose.yml`: `HUB_MONGO_URI`, `REDIS_URL`, deps mongo/redis
- nginx `hub-api.conf`: `location /api/`

### Tests
- `packages/hub-api/tests/`: **14 passed** (info + admin API + syncacl publish mock)

## Fitxers nous/modificats (hub-api)

```
src/hub_api/{config,db,auth,roles,store,component_catalog,exceptions_store,seed,main}.py
src/hub_api/routers/api.py
src/hub_api/services/syncacl.py
tests/{conftest,test_admin_api,test_info}.py
scripts/seed-hub-mongo.py
deploy/nginx/conf.d/hub-api.conf
docker-compose.yml, .env.example
```

## Pendents (fora MVP feature 9)
- UI Angular (feature 10)
- hubclient (feature 11)
- syncacl complet amb fetch subscriptions MAX + expansió LDAP
- Cutover ZODB export PRE/PRO

## Review

**Veredicto:** APPROVED (2026-07-10)  
**Informe:** [review_009-migrate_hub_api_admin.md](./review_009-migrate_hub_api_admin.md)

- Gate: `./init.sh` + `./init-brownfield.sh` verd; **14** pytest hub-api passen.
- PO code + guard code APPROVED; a11y/design N/A.
- Deute no bloquejant: pytest mutacions/exceptions; mock httpx checktoken; `styles` a `/info`.
