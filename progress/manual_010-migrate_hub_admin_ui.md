# Manual smoke — feature 10 migrate_hub_admin_ui

## Paritat login amb legacy

El hub **antic no té LDAP al formulari**. Flux legacy (`login.py`):

1. Formulari `username` + `password` + `domain`
2. `Connector.authenticate()` → **OAuth Osiris del domini** (`domain.oauth_server`)
3. Osiris valida credencials (LDAP darrere)
4. Guarda `oauth_token` a sessió

Flux nou (**igual**):

1. Formulari Angular → `POST /api/auth/login`
2. hub-api → `POST {oauth_server}/token` (max-auth)
3. max-auth → LDAP (`.env` `LDAP_*`)
4. Guarda token a `sessionStorage`

**LDAP dins hub** (legacy) només per serveis admin: `syncldapgroup`, components `ldapserver` — **defer** MVP feature 10.

**Confusió habitual:** `restricted` és el **Manager** hub (seed) i el **usuari de servei** (`restricted_user_token` al ini). El login del formulari sempre demana **contrasenya LDAP** d'aquell usuari — el token JWT del ini **no** és password.

**Bug fix 2026-07-10:** hub-api en Docker no podia contactar `localhost:8000` (max-api). Després d'un OAuth LDAP correcte, el login fallava en silenci. Cal `docker compose build hub-api && docker compose up -d hub-api`.

## Prerequisits (una vegada)

```bash
cd max-platform && python scripts/seed-hub-mongo.py --defaults ../maxserver/config/templates/ulearnhub_defaults.json --hub-info config/hub-info.json.dev --instances-ini config/instances.ini.dev --mongo-uri mongodb://localhost:27018
```

```bash
cd max-platform/packages/hub-admin && npm ci && npm run build && cd ../.. && docker compose build hub-api && docker compose up -d
```

**Login UI (formulari):** usuari **LDAP real** + contrasenya LDAP — p. ex. `ulearn.user1` (abacus).  
**No** posar el `restricted_user_token` del ini com a contrasenya: és un JWT de servei, no password.

**Manager hub:** el seed assigna Manager al `restricted_user` del ini (`restricted` a abacus). Si entres amb un altre usuari LDAP, primer cal donar-li rol Manager (curl §3) o usar `restricted` **només si** tens la seva contrasenya LDAP.

---

## 0. Health, SPA i /info

```bash
curl -s http://localhost:8882/health | jq .
```

```bash
curl -s http://localhost:8882/info | jq 'keys | length'
```

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8882/
```

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8882/maxui/maxui.min.js
```

Esperat: health OK, `/info` ≥12 claus, SPA i maxui **200**. Si `502` → `docker compose build hub-api && docker compose up -d hub-api nginx`.

---

## 1. Login BFF (abacus)

Substitueix `<LDAP_PASS>` per la contrasenya LDAP de l'usuari (p. ex. `ulearn.user1`):

```bash
curl -s -X POST http://localhost:8882/api/auth/login -H "Content-Type: application/json" -d '{"domain":"abacus","username":"ulearn.user1","password":"<LDAP_PASS>"}' | jq .
```

Esperat: **200** amb `username`, `displayName`, `avatar`, `oauth_token`, `max_server_url`, `domain`, `hub_roles`.

**UI:** http://localhost:8882/login — després del login redirect a **`/abacus/`** (consola domini). Admin global (`/`) només via enllaç «Admin global» al sidebar (Managers).

**Alternativa:** http://localhost:8882/abacus/login

---

## 2. Admin root (headers amb token del login)

Després del login, copia `oauth_token` del JSON com a `<TOKEN>` (o usa el token `restricted` del ini si només proves API):

**Token abacus `restricted` (ini):**  
`eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5Njk2MzIsInN1YiI6InJlc3RyaWN0ZWQifQ.jflNlJNhs478i9h3XGy5MH8HjZOecGBHaTQ12s0JWJs`

```bash
curl -s http://localhost:8882/api/deployments -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5Njk2MzIsInN1YiI6InJlc3RyaWN0ZWQifQ.jflNlJNhs478i9h3XGy5MH8HjZOecGBHaTQ12s0JWJs" -H "X-Oauth-Domain: abacus" -H "X-Oauth-Scope: widgetcli" | jq 'length'
```

```bash
curl -s http://localhost:8882/api/domains -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5Njk2MzIsInN1YiI6InJlc3RyaWN0ZWQifQ.jflNlJNhs478i9h3XGy5MH8HjZOecGBHaTQ12s0JWJs" -H "X-Oauth-Domain: abacus" -H "X-Oauth-Scope: widgetcli" | jq 'length'
```

```bash
curl -s http://localhost:8882/api/users -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5Njk2MzIsInN1YiI6InJlc3RyaWN0ZWQifQ.jflNlJNhs478i9h3XGy5MH8HjZOecGBHaTQ12s0JWJs" -H "X-Oauth-Domain: abacus" -H "X-Oauth-Scope: widgetcli" | jq .
```

**UI:** http://localhost:8882/ → sidebar Deployments, Domains, Users, Exceptions.

---

## 3. Consola domini abacus

Login consola: http://localhost:8882/abacus/login (mateix LDAP que §1).

```bash
curl -s "http://localhost:8880/abacus/people?username=restricted&limit=5" -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5Njk2MzIsInN1YiI6InJlc3RyaWN0ZWQifQ.jflNlJNhs478i9h3XGy5MH8HjZOecGBHaTQ12s0JWJs" -H "X-Oauth-Scope: widgetcli" | jq 'length'
```

```bash
curl -s "http://localhost:8880/abacus/contexts?limit=5" -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5Njk2MzIsInN1YiI6InJlc3RyaWN0ZWQifQ.jflNlJNhs478i9h3XGy5MH8HjZOecGBHaTQ12s0JWJs" -H "X-Oauth-Scope: widgetcli" | jq 'length'
```

**UI:** http://localhost:8882/abacus/ → dashboard (maxUI), Users, Contexts, Api, Exceptions.

---

## 4. Impersonate (Manager)

Només amb sessió Manager (`restricted` o usuari amb rol Manager):

```bash
curl -s -X POST http://localhost:8882/api/auth/impersonate -H "Content-Type: application/json" -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5Njk2MzIsInN1YiI6InJlc3RyaWN0ZWQifQ.jflNlJNhs478i9h3XGy5MH8HjZOecGBHaTQ12s0JWJs" -H "X-Oauth-Domain: abacus" -H "X-Oauth-Scope: widgetcli" -d '{"domain":"abacus","username":"student1"}' | jq .
```

**UI:** http://localhost:8882/abacus/impersonate/student1 → shell taronja `.impersonated` → «Salir de impersonació».

---

## 5. enginyersbcn

**Token ini:** `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5NzExNjMsInN1YiI6InJlc3RyaWN0ZWQifQ.2B-weBtC0Uw_1cuktsrkvtZjF4HcDgjrPbrm7giA5is`

```bash
curl -s -X POST http://localhost:8882/api/auth/login -H "Content-Type: application/json" -d '{"domain":"enginyersbcn","username":"ulearn.user1","password":"<LDAP_PASS>"}' | jq '.domain,.max_server_url'
```

```bash
curl -s http://localhost:8882/api/domains/enginyersbcn -H "X-Oauth-Username: restricted" -H "X-Oauth-Token: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpYXQiOjE2NTI5NzExNjMsInN1YiI6InJlc3RyaWN0ZWQifQ.2B-weBtC0Uw_1cuktsrkvtZjF4HcDgjrPbrm7giA5is" -H "X-Oauth-Domain: enginyersbcn" -H "X-Oauth-Scope: widgetcli" | jq .
```

**UI:** http://localhost:8882/enginyersbcn/login → consola aïllada del tenant abacus.

---

## Sign-off

| Pas | abacus | enginyersbcn |
|-----|--------|--------------|
| Login UI LDAP | ☐ | ☐ |
| Admin root | ☐ | — |
| Consola + maxUI | ☐ | ☐ |
| Impersonate | ☐ | — |
