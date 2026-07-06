# Entorn dev local — APIs + widget contra Mongo abacus

> **Decisió:** migració Mongo PRE/PRO al final. Aquest entorn és el banc de proves per feature 5 (`migrate_apps`).

## Què tens ara

```
mongodbmax-pre-20260629  →  restore local  →  Docker mongo:8.0.9 :27018
                                              ├── max_abacus      (1056 users, 26391 activity, …)
                                              └── osiris_abacus   (1604 tokens OAuth)
```

Stack modern (`max-platform`):

| Servei | Port | Estat |
|--------|------|-------|
| mongo | 27018 | ✓ dades abacus |
| max-api | 8000 | ✓ lectura Mongo |
| max-auth | 8080 | ✓ LDAP + tokens Mongo |
| hub-api | 8090 | OK (no obligatori per widget directe) |
| max-realtime | 8765 | skeleton (xat — després) |

## Què tens implementat (2026-07-02)

| Component | Estat |
|-----------|-------|
| max-auth 0.2.0 | LDAP per tenant + tokens `osiris_abacus` — **`POST /token` OK** |
| max-auth | checktoken legacy (POST buit / GET JSON dev) |
| max-api 0.2.0 | people, timeline, activities, contexts, avatar placeholder |
| max-platform | Serveis desacoplats via `.env` (sense hardcode als packages) |
| Contract tests | `test_phase_c_abacus.py` — requereix `MAX_TEST_PASSWORD` |
| Postman | `maxserver/docs/postman/max-abacus-local.postman_collection.json` |
| Widget HTML | `max-platform/config/widget-test-local.html` |

Detall: [`impl_migrate_apps.md`](impl_migrate_apps.md)

## Arrancada

```bash
# 1. Mongo amb dades (si encara no ho has fet)
cd ~/Development/Plone/maxserver
./scripts/migrate-mongo/local-pilot.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 \
  --instance abacus --skip-restore   # --skip-restore si ja restaurat

# 2. Stack modern
cd ~/Development/Plone/max-platform
cp .env.example .env
# Edita .env:
#   DEFAULT_INSTANCE=abacus
#   OAUTH_SERVER_TEMPLATE=http://localhost:8080/{instance}
docker compose up --build -d
```

## Què cal implementar (feature 5)

### ~~Prioritat 1 — max-auth + Mongo `osiris_abacus`~~ DONE (2026-07-02)

OAuth password grant amb LDAP real. Prova:

```http
POST http://localhost:8080/abacus/token
Content-Type: application/x-www-form-urlencoded

username=ulearn.user1&password=<LDAP>&grant_type=password&scope=widgetcli
```

### Prioritat 2 — Validació Postman + widget

- Importar col·lecció Postman (veure `docs/postman/`)
- Servir widget: `cd max-platform/config && python3 -m http.server 9000`
- Obrir `http://localhost:9000/widget-test-local.html`

### Prioritat 3 — max-api ampliació

Endpoints mínims per Postman i widget (contracte v3):

| Mètode | Path | Ús |
|--------|------|-----|
| GET | `/{instance}/info` | Ja existeix (stub) |
| GET | `/{instance}/people/{username}` | Perfil usuari |
| GET | `/{instance}/people/{username}/activities` | Timeline widget |
| GET | `/{instance}/people/{username}/avatar` | Avatar (filesystem o placeholder) |
| GET | `/{instance}/contexts/{hash}` | Comunitat |

Headers OAuth (com legacy):

```
X-Oauth-Token: <access_token>
X-Oauth-Username: ulearn.user2
X-Oauth-Scope: widgetcli
```

**Prova Postman (objectiu):**

```http
GET http://localhost:8000/abacus/people/ulearn.user2/activities?limit=10
X-Oauth-Token: ...
X-Oauth-Username: ulearn.user2
X-Oauth-Scope: widgetcli
```

Referència legacy: `https://max.beta.upcnet.es/docs/v3/ca/index.html`

### Prioritat 3 — CORS

El widget corre al navegador (HTML local o static). max-api i max-auth han d'exposar CORS per `localhost` / `file://` durant dev.

## Widget max.ui5.js (sense reescriure)

El widget **no es migra** — només canvia on apunta. Config mínima (`presets/templates/base.json`):

```json
{
  "maxServerURL": "http://localhost:8000/abacus",
  "maxServerURLAlias": "http://localhost:8000/abacus",
  "maxTalkURL": "ws://localhost:8765/abacus/ws",
  "username": "ulearn.user2",
  "language": "ca",
  "oAuthGrantType": "password"
}
```

### HTML de prova local

Servir static des de maxserver (Grunt build del widget):

```bash
cd ~/Development/Plone/maxserver/src/max.ui5.js
# npm install && grunt  (si cal rebuild)
python3 -m http.server 9000
```

Pàgina mínima (`test-local.html`):

```html
<!DOCTYPE html>
<html>
<head>
  <script src="builds/5.1.12/maxuiactivity.min.js"></script>
</head>
<body>
  <div id="maxui-activity"></div>
  <script>
    $('#maxui-activity').maxui({
      maxServerURL: 'http://localhost:8000/abacus',
      username: 'ulearn.user2',
      language: 'ca',
      disableConversations: true   // sense STOMP fins tenir max-realtime
    });
  </script>
</body>
</html>
```

Obrir `http://localhost:9000/test-local.html` (després d'implementar APIs + OAuth).

### Limitacions fins implementar tot

| Funcionalitat | Requisit |
|---------------|----------|
| Timeline activitats | max-api activities + OAuth |
| Avatars | GET avatar (placeholder OK inicialment) |
| Xat STOMP | max-realtime + Redis — **després** |
| Adjunts/imatges | `var/repository` rsync o GridFS (feature 7) — **després** |

## Postman — flux complet

```mermaid
sequenceDiagram
  participant P as Postman / Widget
  participant A as max-auth :8080
  participant M as max-api :8000
  participant DB as Mongo :27018

  P->>A: POST /abacus/token
  A->>DB: osiris_abacus.tokens
  A-->>P: access_token
  P->>M: GET /abacus/people/ulearn.user2/activities + X-Oauth-*
  M->>A: checktoken
  M->>DB: max_abacus.activity
  M-->>P: JSON activities
```

## Què NO cal ara

- Cluster PRE Mongo 8.x (feature 3 U1–U7) — **al final**
- rsync `var/avatars` — avatars placeholder fins feature 7 o rsync manual
- nginx everdell — localhost directe n'hi ha prou
- hub-api `/info` — widget pot configurar URLs a mà en dev

## Referències

- [`migrate-mongo-local-pilot.md`](migrate-mongo-local-pilot.md) — restore dump PRE
- [`migrate-mongo-consultas.pdf`](migrate-mongo-consultas.pdf) — consultes mongosh
- [`specs/migrate_apps/spec.md`](../specs/migrate_apps/spec.md) — feature 5
- [`progress/explore_ui_clients.md`](../progress/explore_ui_clients.md) — flux OAuth widget
