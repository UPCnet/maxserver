# Nginx deploy — feature 5 migrate_apps

- **Data:** 2026-07-02
- **Estat:** config local **DONE**; PRE smoke pendent

## Entregat (max-platform)

| Fitxer | Descripció |
|--------|------------|
| `deploy/nginx/nginx.conf` | Upstreams + include conf.d |
| `deploy/nginx/conf.d/max-api.conf` | :8880 — REST + WS + hub fallback |
| `deploy/nginx/conf.d/max-auth.conf` | :8881 — OAuth |
| `deploy/nginx/conf.d/hub-api.conf` | :8882 — `/info` |
| `deploy/nginx/snippets/cors-*.conf` | Paritat legacy CORS |
| `docker-compose.yml` | Servei `nginx` |
| `scripts/smoke-nginx.sh` | Smoke 3 vhosts |

Pla: [`docs/nginx-stack-modern-plan.md`](../docs/nginx-stack-modern-plan.md)

## Local

```bash
cd max-platform
docker compose up -d nginx
./scripts/smoke-nginx.sh
```

| Port | Vhost | Backend |
|------|-------|---------|
| 8880 | max | max-api + realtime + hub |
| 8881 | oauth | max-auth |
| 8882 | hub | hub-api |

## Pendent PRE

- [ ] Copiar config al host PRE (443 + certs)
- [ ] `token-bypass` allow/deny IPs
- [ ] Contract tests contra URLs PRE
- [ ] Widget ushare contra maxpre
