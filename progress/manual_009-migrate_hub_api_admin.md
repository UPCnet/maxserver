# Manual smoke — feature 9 migrate_hub_api_admin

## Prerequisits

```bash
cd max-platform
# Després de canvis a packages/hub-api cal rebuild (up -d sol no recompila la imatge)
docker compose build hub-api
docker compose up -d mongo redis hub-api max-auth max-api
python scripts/seed-hub-mongo.py --mongo-uri mongodb://localhost:27018
```

El seed assigna **Manager** a cada domini amb el `restricted_user` de `config/instances.ini.dev` (paritat legacy `ulearnhub_defaults.json`: `restricted`, `srv_ushare` a medichem, `intranet` a aspb, etc.).

## 1. Health i /info

```bash
curl -s http://localhost:8090/health | jq .
curl -s http://localhost:8882/info | jq 'keys | length'
curl -s http://localhost:8882/info | jq 'keys'
```

Esperat:

- `health` → `{"status":"ok","service":"hub-api"}`
- `/info` → **`14` claus** al root JSON:
  - **2 globals:** `default_maxserver_url`, `default_app_version`
  - **12 dominis:** `abacus`, `apdcat`, `aspb`, `blanquerna`, `devel`, `enginyersbcn`, `evca`, `generali`, `medichem`, `nanomol`, `provital`, `unite`
- `devel` ve de `ulearnhub_defaults.json` (domini dev legacy); URLs buides si no el fas servir — no és error.
- Si `8882` retorna HTML (`502`) i `jq` falla → `hub-api` caigut o imatge antiga: `docker compose build hub-api && docker compose up -d hub-api`

Dominis obsolets PRO (`upc-test`, `upc`, `upcnet`, `ithinkupc`) **no** han d'aparèixer.

## 2. Auth Manager — GET domain

Usar el **mateix usuari i token** que a la resta del stack local (`instances.ini.dev`):


| Domini       | `restricted_user` | Token                                 |
| ------------ | ----------------- | ------------------------------------- |
| abacus       | `restricted`      | `restricted_user_token` de `[abacus]` |
| enginyersbcn | `restricted`      | token de `[enginyersbcn]`             |
| medichem     | `srv_ushare`      | token de `[medichem]`                 |
| aspb         | `intranet`        | token de `[aspb]`                     |


```bash
# abacus — substitueix TOKEN pel restricted_user_token del ini
curl -s http://localhost:8882/api/domains/abacus -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: <TOKEN>" -H "X-Oauth-Domain: abacus" -H "X-Oauth-Scope: widgetcli" | jq .
```

Esperat: **200**, camps `name`, `title`, `max`, `oauth` amb URLs Docker local.

## 3. syncacl (Redis)

```bash
curl -s -X POST http://localhost:8882/api/domains/abacus/services/syncacl -H "Content-Type: application/json" -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: <TOKEN>" -H "X-Oauth-Domain: abacus" -d '{"context":"http://localhost:8000/abacus/contexts/test","acl":{"users":[{"id":"student1","role":"reader"}]},"permission_mapping":{"reader":["read"]}}'
```

Esperat: **200** amb cos `{}` (resposta buida és normal — legacy també retorna `{}`; el treball va a Redis `syncacl:abacus`). Verificar logs `max-workers` si cal.

## 4. Llista dominis

```bash
curl -s http://localhost:8882/api/domains -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: <TOKEN>" -H "X-Oauth-Domain: abacus" | jq 'length'
```

Esperat: llista amb ≥2 dominis pilot.

## Notes

- **Login hub =** `restricted_user` de chandler/instances.ini (mateix que legacy ulearnhub).
- El rol Manager ve de `hub.admin_users` (seed); no confiar en `X-Oauth-Roles`.
- Usuari sense entrada a `admin_users` → **403** en mutacions admin (encara que el token sigui vàlid).
- `syncldapgroup` retorna **501** en local sense LDAP.

## Sign-off

- **2026-07-10** — Smoke manual revisat per humà: **OK** (health, /info, domains, syncacl).

