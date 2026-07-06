# Discovery — MAX + Osiris stack

**Data:** 2026-06-22 · **Mode:** read-only · **Feature:** `discovery_map`

## Resum executiu

**maxserver** és un monorepo zc.buildout (`mr.developer` → `src/`) que desplega **MAX** (API Pyramid activity-stream), **Osiris** (OAuth 2.0 / JWT) i opcionalment **ulearnhub**, **maxbunny**, MongoDB, RabbitMQ, nginx — via **supervisord** + **chaussette/gevent**.

Producció: nginx a **everdell** termina `max.upcnet.es` i `oauth.upcnet.es`, proxy cap a ports `100{port_index}` (max) i `120{port_index}` (osiris).

Auth: clients obtenen JWT d'Osiris (`POST /token`); MAX valida cada petició cridant Osiris (`POST /checktoken`) amb headers `X-Oauth-Token`, `X-Oauth-Username`, `X-Oauth-Scope`.

MongoDB: **dues bases per instància** — `max_{name}` (dades aplicació) i `osiris_{name}` (tokens OAuth). **Ambdues cal preservar-les en la migració.**

Docs API: [MAX v3 (ca)](https://max.beta.upcnet.es/docs/v3/ca/index.html)

---

## Paquets

| Paquet | Versió (src) | Propòsit | Entry point |
|--------|--------------|----------|-------------|
| **max** | 5.3.27.dev0 | Activity Stream Engine — REST API users, contexts, activities, conversations, messages, subscriptions, push tokens | `max:main` → `config/max.ini` |
| **osiris** | 1.5.8.7.dev0 | OAuth 2.0 (Pyramid, branca jwt). Password grant + validació token | `osiris:make_osiris_app` → `config/osiris.ini` |
| **pyramid_osiris** | 1.0 | Plugin Pyramid per ulearnhub login via maxclient | No usat per max directament |
| **maxclient** | 5.1.5.dev0 | Client HTTP MAX API + OAuth token acquisition | Biblioteca |
| **maxutils** | 1.0.2.dev0 | Helpers MongoDB compartits (max, maxscripts) | Biblioteca |
| **maxscripts** | 5.0.9.dev0 | CLI ops: indexes, security, rabbit, loadtest, dev shell | `max.devel`, `max.mongoindexes`, `maxcli`, … |

---

## Grafo de dependències

```mermaid
flowchart TB
    MX[max] --> MU[maxutils]
    MX --> MC[maxcarrot]
    MS[maxscripts] --> MC
    MS --> MU
    PO[pyramid_osiris] --> MC
    UH[ulearnhub] --> MC
    UH --> PO
    MX -->|POST /checktoken| OS[osiris]
    MC -->|POST /token| OS
```

---

## MongoDB

### Connexió

| Setting | MAX | Osiris |
|---------|-----|--------|
| DB name | `max_${max-config:name}` | `osiris_${osiris-config:name}` |
| Auth | `mongoauth.cfg` (generat, no git) | Mateix |

### Col·leccions MAX (`max_*`)

| Col·lecció | Rol | Notes migració |
|------------|-----|----------------|
| **users** | Usuaris | Arrays embed: `following`, `subscribedTo`, `unsubscribedToPush`, `talkingIn` |
| **contexts** | Comunitats/contexts | `hash`, `url`, `permissions`, `tags` |
| **activity** | Activitats ActivityStreams | Comentaris embed a `replies` |
| **conversations** | Converses xat | `participants` |
| **messages** | Missatges xat | Ref per `contexts.id` |
| **tokens** | Push devices (iOS/Android) | **≠ tokens OAuth** |
| **security** | Roles ACL | Doc únic `roles` |
| **cloudapis** | Credencials Twitter | Opcional |

### Col·leccions Osiris (`osiris_*`)

| Col·lecció | Rol |
|------------|-----|
| **tokens** | JWT emesos: `token`, `username`, `scope`, `issued_at`, `expire_time` |

### Riscos migració MongoDB

1. **Dues bases** per instància — migrar ambdues o forçar re-login
2. **Documents embed** — no export relacional simple
3. **JWT secret** (`osiris.jwt.secret`) — mateix secret o invalidar tokens
4. **ObjectId stability** — mongodump/restore, no regenerar IDs
5. **Fitxers fora Mongo** — avatars (`var/avatars`), repository (`var/repository`)
6. **pymongo legacy** — stack Python 2.7 / pymongo antic; upgrade separat

---

## API MAX (rutes principals)

~90 rutes a `max/routes.py`:

| Categoria | Paths |
|-----------|-------|
| Users | `/people`, subscriptions, timeline, tokens |
| Activities | `/activities`, comments, likes, favorites |
| Contexts | `/contexts`, permissions, tags |
| Conversations | `/conversations`, participants, messages |
| Management | `/info`, `/admin/security/*`, `/admin/maintenance/*` |

Osiris: `/token`, `/checktoken`, `/revoke`, `/token-bypass` (firewall!), `/username`

---

## Desplegament producció (everdell)

```
nginx (max.upcnet.es / oauth.upcnet.es)
    → supervisord/chaussette
        → max :100XX
        → osiris :120XX
        → ulearnhub :160XX
    → MongoDB Docker (mongodbmax.upc.edu)
```

---

## Quarantena / legacy

| Item | Evidència |
|------|-----------|
| **bigmax** | `bigmax-only.cfg`; no s'utilitza |
| **max/rest/fridge/** | Rutes comentades |
| **osiris legacy tween** | Clients antics mobile/widget |
| **Python 2 / Pyramid 1.5** | Blocker major migració runtime |
