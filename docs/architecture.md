# Arquitectura — maxserver (MAX stack UPCnet)

## 1. Visión general

**maxserver** és el buildout que desplega l'ecosistema MAX d'UPCnet: activity stream social,
OAuth, hub multi-tenant, workers de missatgeria i clients web/mòbil.

**Estratègia:** renovació completa (FastAPI, WebSocket gateway, Celery/Redis) amb contracte API v3 estable.
Detall: [`docs/decision-maxserver-renovacio.html`](decision-maxserver-renovacio.html)

### Producció avui (legacy)

```
                    ┌─────────────────────────────────────────┐
                    │  Clients                                 │
                    │  max.ui5.js widget  │  ushare app       │
                    └──────────┬──────────┴─────────┬─────────┘
                               │                      │
                    ┌──────────▼──────────────────────▼─────────┐
                    │  nginx (everdell)                          │
                    │  max.upcnet.es │ oauth.upcnet.es │ hub     │
                    └──────┬─────────────┬──────────────┬───────┘
                           │             │              │
              ┌────────────▼──┐  ┌───────▼──────┐  ┌────▼────────┐
              │  MAX API      │  │  Osiris      │  │  ulearnhub  │
              │  (Pyramid)    │  │  OAuth JWT   │  │  Hub admin  │
              └───────┬───────┘  └──────┬───────┘  └──────┬──────┘
                      │                 │                  │
                      └────────┬────────┴──────────────────┘
                               │
                    ┌──────────▼──────────┐
                    │  MongoDB 5.0.32     │
                    │  max_* + osiris_*   │
                    └──────────┬──────────┘
                               │
         ┌─────────────────────┼─────────────────────┐
         │                     │                     │
┌────────▼────────┐   ┌────────▼────────┐   ┌───────▼────────┐
│  RabbitMQ       │   │  maxbunny       │   │  maxtweety     │
│  (rabbitmax)    │◄──│  (chandler)     │   │  (chandler)    │
│  STOMP :15674   │   │  push, chat,    │   │  Twitter       │
└─────────────────┘   │  syncacl        │   └────────────────┘
                        └─────────────────┘
```

## 2. Capas (`packages[]`)

| Package | Ubicació | Responsabilitat |
|---------|----------|-----------------|
| `max` | `src/max`, maxutils, maxclient, maxscripts | API REST ActivityStreams |
| `osiris` | `src/osiris`, pyramid_osiris | OAuth 2.0 / JWT |
| `hub` | `src/ulearnhub`, hubclient | Registre dominis + admin |
| `workers` | `src/maxbunny`, maxtweety, maxcarrot | Consumers AMQP + push |
| `ui` | `src/max.ui5.js` | Widget activity stream |
| `mobile` | `src/ushare` | App Ionic/Angular |
| `infra` | arrel, `docker/`, `config/` | Buildout, nginx, supervisord |
| `rabbitmax` | `src/rabbitmax` | Broker RabbitMQ Docker |

## 3. Dades crítiques (migració)

| Store | Contingut | Preservació |
|-------|-----------|-------------|
| MongoDB `max_{instance}` | users, contexts, activity, conversations, messages, tokens (push) | **mongodump obligatori** |
| MongoDB `osiris_{instance}` | tokens OAuth JWT | **mongodump obligatori** |
| Filesystem `var/avatars` | Avatars usuaris | Copiar amb apps |
| Filesystem `var/repository` | Fitxers adjunts | Copiar amb apps |
| Hub `/info` config | 12 dominis actius + estils ushare | Seed stack nou; excloure dominis obsolets |
| `config/instances.ini` (chandler) | restricted_user per instància | Migrar al stack nou |
| RabbitMQ | Exchanges/queues/bindings | Regenerable (legacy) o substituït per Redis |

**12 instàncies:** demoupcnet, unite, medichem, nanomol, abacus, generali, provital, blanquerna, aspb, enginyersbcn, evca, apdcat.

## 4. Autenticació

1. Client → Osiris `POST /token` (password grant, scope `widgetcli`)
2. Client → MAX API amb headers `X-Oauth-Token`, `X-Oauth-Username`, `X-Oauth-Scope`
3. MAX → Osiris `POST /checktoken` (validació per petició; cache 60s a MAX via Beaker, veure DOMAIN.md RN-2)
4. Xat temps real: credencials OAuth (legacy STOMP; objectiu WebSocket gateway)
5. Usuari de servei (`restricted_user`): token no revocable — veure `specs/DOMAIN.md` RN-14

## 5. Desplegament producció

| Host | Components | Buildout cfg |
|------|------------|--------------|
| **everdell** | max, osiris, ulearnhub, nginx | `max-only`, `osiris-only`, `ulearnhub-only` |
| **chandler** | maxbunny + maxtweety | **`bunny-only.cfg`** (prod real; marcat DEPRECATED al repo) |
| **Docker** | MongoDB 5.0.32, RabbitMQ rabbitmax | Extern al buildout |

Dev local: `devel-new.cfg` + Docker mongo/rabbit/nginx.

## 6. Principis (arnés brownfield)

1. **Renovació completa** — stack nou amb contracte v3 estable (no lift-and-shift Py2.7)
2. **Mongo first** — backup/restore abans de qualsevol cutover
3. **Spec retroactiu** — quarantena per paquets legacy no usats
4. **Ratchet** — gate no empitjora baseline després de Fase 2

## 7. Quarantena

Paquets a `src/` coneguts però **no actius** o **no portar**: bigmax, max.ui.js, gummanager.libs,
utalk-python-client, rabbitmq_auth_backend_max, rabbitmq-stomp.

Detall: `specs/PROJECT.md` §5.

## 9. Stack modern (GitLab)

Repos separats — veure [`docs/max-platform-repos.md`](max-platform-repos.md):

| Repo | Rol |
|------|-----|
| max-platform | Orquestració (Compose, contract tests, deploy) |
| max-api, max-auth, hub-api | Fase A–B (feature 5) |
| max-realtime | Gateway (feature 4) |
| max-workers | Celery (feature 6) |

**maxserver** = legacy + specs migració. No duplicar buildout per al codi nou.

## 10. Referències

- [`specs/PROJECT.md`](../specs/PROJECT.md) — spec invers complet
- [`specs/DOMAIN.md`](../specs/DOMAIN.md) — regles de negoci
- [`progress/explore_*.md`](../progress/) — discovery Fase 1
- [MAX API v3](https://max.beta.upcnet.es/docs/v3/ca/index.html)
- [Hub /info prod](https://hub.ulearn.upcnet.es/info)
