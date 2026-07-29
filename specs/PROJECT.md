# Spec del proyecto — maxserver (MAX stack UPCnet)

> **Brownfield — mode invers.** Documenta l'estat **actual** del sistema en producció
> i el mapa per migrar-lo a un entorn nou **sense perdre dades MongoDB**.
> Generat a la Fase 1 (Discovery). Validat parcialment amb negoci (2026-06-25).

## 1. Problema y objetivo

**MAX** (Activity Stream and Subscription Enhanced Engine) és la plataforma social/collaborativa
d'UPCnet per comunitats: activity stream, subscripcions, xat en temps real, notificacions push
i integració amb uLearn/Plone.

Aquest repo (**maxserver**) és el **buildout de desplegament** del stack complet: MAX API,
Osiris OAuth, uLearn Hub, workers RabbitMQ, widget web i app mòbil ushare.

**Objectiu (decisió equip):** **renovació completa** del stack (Python 3.12 + FastAPI, WebSocket
gateway, Celery/Redis) amb **contracte API v3 estable** per clients existents, i migració de dades
MongoDB + configuració Hub **després** de validar paritat funcional en staging (strangler).

Documentació API: [MAX v3 (ca)](https://max.beta.upcnet.es/docs/v3/ca/index.html)

**Justificació renovació tecnològica:** [`docs/decision-maxserver-renovacio.pdf`](../docs/decision-maxserver-renovacio.pdf) · [`docs/decision-maxserver-renovacio.html`](../docs/decision-maxserver-renovacio.html)

## 2. Usuarios y casos de uso

| Usuario / rol | Qué necesita hacer |
|---------------|-------------------|
| **Membre comunitat** | Publicar activitats, comentar, m'agrada, favorits, subscriure's a comunitats |
| **Usuari xat** | Converses en temps real des del widget o app |
| **Admin Hub** | Gestionar dominis, desplegaments, usuaris i serveis (ulearnhub) |
| **App mòbil (ushare)** | Activitats, comunitats, xat, agenda, notícies (MAX + Plone) |
| **Operacions** | Desplegar instàncies MAX, sincronitzar missatgeria amb Mongo |
| **Integració uLearn** | Sync ACL comunitats Plone → MAX (worker syncacl) |

## 3. Alcance del MVP (estado actual — no planificado)

El sistema **ya en producción** incluye:

- API REST MAX v3 (Pyramid) per instància multi-tenant
- OAuth 2.0 Osiris (JWT, branca jwt)
- uLearn Hub (registre dominis + admin AngularJS)
- Widget activity stream max.ui5.js (embed a Hub i portals)
- App mòbil ushare (Ionic/Angular)
- Workers maxbunny (conversations, push, syncacl) — **maxtweety/Twitter fora de l'actualització** (clients no el fan servir)
- MongoDB 5.0.32 (Docker) + RabbitMQ Docker (rabbitmax)
- Nginx reverse proxy (max.upcnet.es, oauth.upcnet.es)

## 4. No-objetivos (fuera de alcance inmediato)

- Recuperar paquets en quarantena (bigmax, max.ui.js, gummanager.libs, utalk-python-client)
- Portar plugins Erlang legacy (`rabbitmq_auth_backend_max`, `rabbitmq-stomp` custom)
- Mantenir Python 2.7 com a objectiu final (només referència durant transició)
- Validar totes les regles de domini `(observada, no validada)` — requereix negoci humà

## 5. Capas del repositorio → `packages[]`

Layout **unified**: codi a `src/<paquet>/`; buildout a l'arrel.

| Capa (package) | Carpeta(s) | Stack | Superficie UI | Rol | Estat |
|----------------|------------|-------|---------------|-----|-------|
| `max` | `src/max`, `src/maxutils`, `src/maxclient`, `src/maxscripts` | Python 2.7, Pyramid 1.5, pymongo | no | API activity stream | **Actiu (legacy)** |
| `osiris` | `src/osiris`, `src/pyramid_osiris` | Python, Pyramid, JWT | no | OAuth 2.0 server | **Actiu (legacy)** |
| `hub` | `src/ulearnhub`, `src/hubclient` | Pyramid, ZODB, AngularJS 1.x | sí (admin) | Registre dominis + host widget | **Actiu (legacy)** |
| `workers` | `src/maxbunny`, `src/maxcarrot` (+ `src/maxtweety` legacy, no migrar) | Python, AMQP | no | Consumers Rabbit + push | **Actiu (legacy)** |
| `ui` | `src/max.ui5.js` | jQuery, Grunt, STOMP | sí (widget) | Activity stream embeddable | **Actiu** |
| `mobile` | `src/ushare` | Ionic 7, Angular 16, Capacitor | sí (app) | Client mòbil uShare | **Actiu** |
| `infra` | arrel repo, `docker/`, `config/`, `etc/` | zc.buildout, Docker, nginx, supervisord | no | Desplegament i configs | **Actiu** |
| `rabbitmax` | `src/rabbitmax` | Erlang, RabbitMQ upstream | no | Broker Docker nou | **Actiu (extern buildout)** |

### Stack modern (repos GitLab — fora d'aquest repo)

Decisió 2026-06-26: **repo nou per stack modern**, no buildout zc.buildout.

| Repo GitLab | Rol | Feature |
|-------------|-----|---------|
| **max-platform** | Docker Compose, contract tests v3, deploy PRE/PRO | meta |
| **max-api** | FastAPI REST v3 | 5 |
| **max-auth** | OAuth adapter Osiris | 5 |
| **hub-api** | Hub `/info` + admin | 5 |
| **max-realtime** | WebSocket gateway | 4 |
| **max-workers** | Celery + Redis (conversations, push, syncacl) | 6 |

Detall: [`docs/max-platform-repos.md`](../docs/max-platform-repos.md). **maxserver** conserva specs, legacy i baseline Py2.7.

### Quarantena (conegut, no tocar encara)

| Carpeta | Motiu quarantena |
|---------|------------------|
| `src/bigmax` | Router multi-instància legacy; no s'utilitza |
| `src/max.ui.js` | Widget v4; substituït per max.ui5.js |
| `src/gummanager.libs` | Generador entorns antic; no funciona |
| `src/utalk-python-client` | Client Python STOMP; no s'utilitza |
| `src/rabbitmq_auth_backend_max` | Plugin auth OAuth per Rabbit 3.3.5 legacy — **no portar** |
| `src/rabbitmq-stomp` | Plugin STOMP custom per Rabbit 3.3.5 legacy — **no portar** |

## 6. Restricciones

- **Dades MongoDB:** obligatori preservar `max_<instance>` + `osiris_<instance>` per instància
- **Fitxers fora Mongo:** avatars i repository al filesystem
- **Multi-tenant:** 12 instàncies actives (veure §6.1)
- **Integració Plone:** ushare i syncacl depenen de uLearn/Plone extern
- **Producció actual:** everdell (apps) + chandler (workers) + Docker (Mongo + Rabbit)

### 6.1 Instàncies MAX en producció

| Instància | MongoDB `max_*` | MongoDB `osiris_*` | `restricted_user` (chandler) |
|-----------|-----------------|---------------------|------------------------------|
| demoupcnet | max_demoupcnet | osiris_demoupcnet | restricted |
| unite | max_unite | osiris_unite | restricted |
| medichem | max_medichem | osiris_medichem | **srv_ushare** |
| nanomol | max_nanomol | osiris_nanomol | restricted |
| abacus | max_abacus | osiris_abacus | restricted |
| generali | max_generali | osiris_generali | restricted |
| provital | max_provital | osiris_provital | restricted |
| blanquerna | max_blanquerna | osiris_blanquerna | restricted |
| aspb | max_aspb | osiris_aspb | **intranet** |
| enginyersbcn | max_enginyersbcn | osiris_enginyersbcn | restricted |
| evca | max_evca | osiris_evca | restricted |
| apdcat | max_apdcat | osiris_apdcat | restricted |

**Total: 12 tenants → 24 bases MongoDB** (+ avatars/repository per instancia).

Config workers: `config/instances.ini` a chandler (per secció: `server`, `restricted_user`, `restricted_user_token`, `language`). Camp `hashtag` (maxtweety) **no s'inclou** al stack nou.

### 6.2 Contracte Hub `/info` (ushare)

Font: [https://hub.ulearn.upcnet.es/info](https://hub.ulearn.upcnet.es/info)

**Dominis actius** (12 instàncies producció): `demoupcnet`, `unite`, `medichem`, `nanomol`, `abacus`, `generali`, `provital`, `blanquerna`, `aspb`, `enginyersbcn`, `evca`, `apdcat`.

**Dominis obsolets** (encara al JSON però **ja no existeixen**): `upc-test`, `upc`, `upcnet`, `ithinkupc` — excloure de migració Hub i netejar al stack nou.

**Camps per domini actiu** (ushare els consumeix):

| Camp | Obligatori | Exemple |
|------|----------|---------|
| `max_server_url` | sí | `https://max.upcnet.es/demoupcnet` |
| `plone_server_url` | sí (majoría) | `https://ushare.demo.ithinkupc.com` |
| `plone_catalog_path` | sí (majoría) | `/5/demoupcnet` |
| `styles` | opcional | colors, logos, splash |

Globals: `default_maxserver_url`, `default_app_version` (ios/android).

**Nota:** `evca` i `apdcat` comparteixen `max_server_url` (`https://max.upcnet.es/apdcat`) amb `plone_catalog_path` diferent.

### 6.3 Entorn PRE (validació abans de migració PRO)

**Regla:** abans de qualsevol cutover a producció (everdell/chandler), cal validar el stack nou **sencer** a l'entorn PRE existent.

| Recurs | URL PRE |
|--------|---------|
| Hub `/info` | [https://hubpre.upc.edu/info](https://hubpre.upc.edu/info) |
| MAX API | `https://maxpre.upc.edu/{instance}` |
| OAuth | `https://oauthpre.upc.edu/{instance}` |

**Limitació:** no totes les instàncies de producció (§6.1) existeixen a hubpre. Les proves de migració es fan només amb els tenants PRE disponibles:

| Instància PRE | Notes |
|---------------|-------|
| `abacus` | Paritat amb prod |
| `enginyersbcn` | Paritat amb prod |
| `miranza` | Només PRE |
| `provital` | Paritat amb prod |
| `xaradpd` | Només PRE (equivalent funcional `apdcat` prod) |
| `unite` | Paritat amb prod |

**6 tenants PRE** — suficients per smoke OAuth, REST v3, Hub `/info`, xat, push, syncacl i workers Celery abans del cutover PRO.

Instàncies prod **sense** equivalent PRE (`demoupcnet`, `medichem`, `nanomol`, `generali`, `blanquerna`, `aspb`, `evca`, `apdcat`): validació indirecta via contract tests + tenants PRE; cutover PRO per tenant un cop PRE OK.

## 7. Estat actual vs objectiu (renovació)

| Aspecte | Avui (producció legacy) | Objectiu renovació |
|---------|-------------------------|---------------------|
| Runtime API/OAuth | Python 2.7, Pyramid 1.5 | Python 3.12 + FastAPI |
| Auth | Osiris JWT | max-auth (adapter Osiris + IdP) |
| Xat temps real | Rabbit STOMP + plugin Erlang OAuth | WebSocket gateway + Redis |
| Workers | maxbunny (Py2.7); maxtweety legacy | Celery 5 + Redis — **només** conversations, push, syncacl |
| Hub | ulearnhub Pyramid + AngularJS | hub-api FastAPI + Angular 20 |
| MongoDB | Docker 5.0.32 mongodbmax | **8.x** — mongodump/restore + rsync var/ (spec feature 3) |
| Widget | max.ui5.js jQuery/STOMP | Adapter temporal o widget modern (contracte v3) |
| Clients | ushare, widget, Plone | **Sense canvis** fins validar paritat |

### Seqüència renovació (decision doc §6)

1. Construir stack nou amb contract tests contra `max.beta.upcnet.es` / Hub prod
2. **Validar paritat OAuth + REST + xat + push a PRE** ([hubpre.upc.edu/info](https://hubpre.upc.edu/info), tenants §6.3) — **abans** de tocar PRO
3. Backup Mongo (`max_*` + `osiris_*`) + fitxers var/ + seed Hub config
4. Restore Mongo al cluster PRE; smoke amb 6 tenants §6.3; després restore PRO
5. Cutover DNS PRO; smoke tests OAuth + widget + push + syncacl
6. Rollback plan: mongodump pre-cutover

## 8. Topologia d'arquitectura

### Avui (legacy producció)

```mermaid
flowchart TB
  subgraph clients [Clients]
    Widget[max.ui5.js widget]
    App[ushare app]
    Plone[uLearn Plone]
  end

  subgraph everdell [everdell.upc.edu]
    Nginx[nginx max/oauth]
    MAX[MAX API :100XX]
    OS[Osiris OAuth :120XX]
    Hub[ulearnhub :160XX]
  end

  subgraph chandler [chandler.upc.edu bunny-only.cfg]
    Bunny[maxbunny]
    Tweety[maxtweety legacy]
  end

  subgraph docker [Docker]
    Mongo[(MongoDB 5.0.32 max_* + osiris_*)]
    RMQ[RabbitMQ rabbitmax STOMP :15674]
  end

  Widget --> Nginx
  App --> Hub
  App --> MAX
  App --> Plone
  Widget --> MAX
  Widget -->|STOMP xat| RMQ
  Nginx --> MAX
  Nginx --> OS
  Nginx --> Hub
  Nginx -->|/stomp /ws| RMQ
  MAX --> OS
  MAX --> Mongo
  MAX -->|publish| RMQ
  OS --> Mongo
  Hub --> OS
  Hub --> MAX
  Bunny --> RMQ
  Bunny --> MAX
  Bunny -->|FCM| Firebase[Firebase push]
  Tweety --> RMQ
  Plone -->|syncacl| Hub
```

### Objectiu (renovació)

```mermaid
flowchart TB
  subgraph clients2 [Clients existents]
    Widget2[max.ui5.js / ushare]
  end
  subgraph newStack [Stack nou]
    API[max-api FastAPI]
    Auth[max-auth OAuth]
    WSGW[WebSocket gateway]
    Workers[Celery conversations push syncacl]
  end
  subgraph data [Dades preservades]
    Mongo2[(Mongo max_* + osiris_*)]
    HubCfg[Hub config JSON]
  end
  clients2 -->|contracte v3 estable| API
  clients2 --> Auth
  clients2 --> WSGW
  API --> Mongo2
  Auth --> Mongo2
  Workers --> Mongo2
  Workers --> API
```

## 9. Roadmap de features → `feature_list.json`

| id | name | package | Qué entrega (1 línea) |
|----|------|---------|------------------------|
| 1 | discovery_map | — | Mapa codi + PROJECT.md invers + DOMAIN.md |
| 2 | baseline_capture | — | BASELINE.md + metrics + gate ratchet |
| 3 | migrate_mongo_plan | infra | Spec migració MongoDB (dump/restore, 12 instàncies) |
| 4 | migrate_messaging_plan | infra | Spec missatgeria: WebSocket gateway + Celery (substitueix STOMP legacy) |
| 5 | migrate_apps_plan | max | Spec desplegament stack nou (max-api, max-auth, hub-api) |
| 6 | migrate_workers_plan | workers | Spec workers Celery (substitueix maxbunny; **sense** maxtweety) |
| 7 | migrate_blobs_gridfs | max | GridFS avatars + attachments |
| 8 | migrate_conversations_rest_plan | max | Paritat REST converses (widget xat complet) |
| 9 | migrate_hub_api_admin | hub | Hub REST admin (ulearnhub `/api/*`) + Mongo + auth + syncacl |
| 10 | migrate_hub_admin_ui | hub | Consola ULearn HUB Angular 20 (admin + dominio) |
| 11 | migrate_hubclient | hub | Cliente Python hubclient → nuevo hub-api `/info` |
| 12 | migrate_widget_ui | ui | Reescriptura React `max-ui.js`: activity + chat; paritat STOMP; Volto-ready |
| 13 | migrate_ops_logging | infra | Logs JSON + request_id → ES; log_channel workers (paridad legacy) |

## 10. Decisions tancades (validació negoci 2026-06-25)

| Pregunta | Decisió |
|----------|---------|
| Instàncies producció | 12 tenants (§6.1) |
| Chandler buildout | **`bunny-only.cfg`** — maxbunny actiu; maxtweety encara al repo/chandler però **fora de l'actualització** |
| Auth xat temps real | **No portar plugins Erlang.** WebSocket gateway amb validació OAuth (mateixa semàntica que avui) |
| maxtweety / Twitter | **Excloure** del stack nou — confirmació clients (2026-06-29): no el fan servir |
| Python 2→3 | **No és pregunta separada** — cobert per renovació completa (§7) |
| Hub `/info` | Contracte documentat §6.2; dominis obsolets a excloure |
| Validació pre-PRO | Entorn PRE §6.3; 6 tenants (`abacus`, `enginyersbcn`, `miranza`, `provital`, `xaradpd`, `unite`) abans cutover PRO |
| Tokens OAuth | Revocació usuaris normals sí; usuari de servei no revocable (RN-13..15). TTL `expiry=0` — sense caducitat (RN-17) |
| Activitat destacada | `POST /activities/{id}/flag` — capdamunt timeline + fons gris widget (RN-16) |

## 11. Preguntas abiertas

_(Cap — regles de domini RN-1..RN-17 validades.)_

## 12. Referències discovery

- `progress/explore_max_osiris.md`
- `progress/explore_rabbitmq_workers.md`
- `progress/explore_ui_clients.md`
- `progress/explore_buildout_infra.md`
- [README buildout](https://github.com/UPCnet/maxserver/blob/master/README.rst)
- [MAX API v3 docs](https://max.beta.upcnet.es/docs/v3/ca/index.html)
- [Hub /info prod](https://hub.ulearn.upcnet.es/info)
