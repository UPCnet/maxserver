# Nginx — stack modern (forma més fàcil)

> Com substituir els templates legacy de `config/templates/nginx/` sense 12 processos ni 12 `*.conf` per tenant.

## Què teníem (legacy buildout)

| Fitxer template | Vhost | Backend |
|-----------------|-------|---------|
| `max-server.conf.template` | `max.upcnet.es` | `include max-instances/*.conf` → **1 proc MAX per tenant** (port `100X`) |
| `osiris-server.conf.template` | `oauth.upcnet.es` | `include osiris-instances/*.conf` → **1 proc Osiris per tenant** (port `120X`) |
| `ulearnhub-server.conf.template` | `hub.ulearn.upcnet.es` | ulearnhub ZODB (6546) |

Cada tenant tenia un snippet generat, p.ex. `config/max-instances/demoupcnet.conf`:

```nginx
location ~ ^/demoupcnet/(.*) {
  rewrite ^/demoupcnet/(.*) /$1 break;
  proxy_pass http://host.docker.internal:6543;  # port únic per instància
}
```

**Problema:** 12 tenants = 12 ports MAX + 12 ports Osiris + 24 fitxers nginx + supervisord.

## Què tenim ara (max-platform)

| Servei | Port | Multi-tenant |
|--------|------|--------------|
| max-api | 8000 | `/{instance}/people/...` dins FastAPI |
| max-auth | 8080 | `/{instance}/token` |
| hub-api | 8090 | `/info` (+ hub UI quan calgui) |
| max-realtime | 8765 | `/{instance}/ws` |

**Clau:** el tenant ja va al path (`/abacus/...`), no cal escollir backend per port.

## Estratègia recomanada — 3 vhosts, 0 conf per tenant

Mateixos hostnames públics que avui; canvia només l'upstream (un sol contenidor per rol).

### 1. `oauth.upcnet.es` → max-auth

Substitueix `osiris-server.conf.template` + `osiris-instances/*.conf`:

```nginx
upstream max_auth { server max-auth:8080; }

server {
  listen 443 ssl;
  server_name oauth.upcnet.es;
  client_max_body_size 42k;

  location ~ ^/(?<instance>[^/]+)/(token|checktoken|revoke|token-bypass)$ {
    proxy_pass http://max_auth/$instance/$2;
    include cors-headers.conf;  # reutilitzar del legacy
  }
}
```

`token-bypass`: mateix `allow/deny` per IP que avui (`bypass_ips` al seed/config).

### 2. `max.upcnet.es` → max-api (+ hub + realtime)

Substitueix `max-server.conf.template` + `max-instances/*.conf`:

```nginx
upstream max_api      { server max-api:8000; }
upstream hub_api      { server hub-api:8090; }   # o ulearnhub fins cutover UI
upstream max_realtime { server max-realtime:8765; }

server {
  listen 443 ssl;
  server_name max.upcnet.es;
  client_max_body_size 500M;
  include cors-headers.conf;
  include cors-preflight.conf;

  # WebSocket / STOMP (feature 4)
  location ~ ^/(?<instance>[^/]+)/ws {
    proxy_pass http://max_realtime/$instance/ws;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
  }

  # REST MAX v3 — mateixes rutes que el spec migrate_apps §3
  location ~ ^/(?<instance>[^/]+)/(people|contexts|activities|conversations|messages|info)(/.*)?$ {
    proxy_pass http://max_api/$instance/$2$3$is_args$args;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
  }

  # Avatars filesystem (fins feature 7 GridFS) — copiar lògica de max-root-instance.conf.template
  location ~ ^/people/([^/][^/])([^/]+)/avatar {
    root /var/avatars/people;
    try_files /$1/$1$2 @proxy_to_max_api;
  }

  # Tot el que no és API → hub (widget static, embed Plone, etc.)
  location ~ ^/(?<instance>[^/]+)/(?!people|contexts|activities|conversations|messages|info|ws) {
    proxy_pass http://hub_api/$instance/$1;
  }

  location @proxy_to_max_api {
    proxy_pass http://max_api;
  }
}
```

**No cal generar** `demoupcnet.conf`, `abacus.conf`, etc. El regex `(?<instance>[^/]+)` cobreix els 12 dominis actius.

### 3. `hub.ulearn.upcnet.es` → hub-api

Substitueix `ulearnhub-server.conf.template`:

```nginx
location /info { proxy_pass http://hub_api/info; }
location / { proxy_pass http://hub_api; }  # admin UI quan existei
```

## On viu la config (max-platform)

**Implementat** (2026-07-02):

```
max-platform/
  deploy/nginx/
    nginx.conf
    conf.d/max-api.conf
    conf.d/max-auth.conf
    conf.d/hub-api.conf
    snippets/cors-headers.conf
    snippets/cors-preflight.conf
    snippets/proxy-common.conf
  docker-compose.yml      # servei nginx:1.27-alpine
  scripts/smoke-nginx.sh
```

Detall: [`max-platform/deploy/nginx/README.md`](../../max-platform/deploy/nginx/README.md) · progress: [`progress/impl_nginx_stack.md`](../progress/impl_nginx_stack.md)

`instances.ini` / `hub-info.json.dev` continuen sent la **font de veritat** dels tenants (URLs ushare, tokens restricted); nginx **no** els necessita si usem regex.

## Rollout PRE → PRO

1. **PRE:** `maxpre.upcnet.es`, `oauthpre…`, `hubpre…` → mateixos 3 fitxers, canviar només `server_name` i certs.
2. **Smoke:** contract tests v3 + widget contra PRE (mateixos paths `/{instance}/…`).
3. **PRO:** strangler — un tenant pilot (`unite`), després la resta; rollback = revertir DNS/nginx al buildout legacy (RF-8 spec).
4. **No tocar** clients Plone/ushare: les URLs del hub `/info` segueixen igual.

## Què NO cal fer

- ❌ 12 entrades upstream per tenant
- ❌ Regenerar `max-instances/*.conf` per cada client nou (afegir tenant = afegir seed hub + Mongo, nginx ja el cobreix)
- ❌ Duplicar lògica CORS/OPTIONS (reutilitzar snippets legacy)

## Referències

- Legacy templates: `maxserver/config/templates/nginx/`
- Spec paths: `specs/migrate_apps/spec.md` §3, §4
- Dev local sense nginx: ports directes (`docs/local-urls.md`) — nginx només PRE/PRO
