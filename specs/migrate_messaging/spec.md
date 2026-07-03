# Spec — 4-migrate_messaging: Missatgeria WebSocket gateway + Redis (substitueix STOMP legacy)

- **Feature id:** 4
- **Estado del spec:** draft
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Dependencia:** feature 3 (`migrate_mongo`) — topologia es reconstrueix des de Mongo post-restore

## 1. Contexto y objetivo

Avui el temps real MAX passa per **RabbitMQ STOMP/Web-STOMP** (`:15674`) amb plugins Erlang custom (`rabbitmq_auth_backend_max`, `rabbitmq-stomp`) que **no es portaran** a la renovació.

L'objectiu és especificar la **substitució** per:
- **WebSocket gateway** amb validació OAuth equivalent al legacy (RN-6, RN-7, RN-11)
- **Redis** com a bus de missatgeria (pub/sub o streams)
- **Celery** com a consumidors (detall de tasques a feature 6 — aquí només el contracte d'interfície)

El widget `max.ui5.js` i ushare **no canvien** fins validar paritat (strangler).

## 2. Alcance

**Entra:**
- Inventari legacy STOMP/Rabbit (ports, nginx, exchanges, cues)
- Contracte OAuth del gateway (equivalent `rabbit_auth_backend_max`)
- Contracte wire MaxCarrot (xat + notificacions activity)
- Mapatge Rabbit → Redis (equivalència funcional)
- Cutover nginx (`/stomp`, `/ws`) i plan de retirada Rabbit
- Checklist paritat PRE (abans de PRO)

> **Entorn de proves:** [hubpre.upc.edu/info](https://hubpre.upc.edu/info) — tenants §6.3 PROJECT.md.

**NO entra (explícito):**
- Implementació Celery tasks (feature 6 `migrate_workers_plan`)
- Portar `src/rabbitmq_auth_backend_max` ni `src/rabbitmq-stomp` (quarantena)
- Canvis al widget max.ui5.js / ushare (feature 5+ o post-paritat)
- Migració MongoDB (feature 3)
- Desplegament max-api / max-auth (feature 5)

## 3. Legacy — inventari verificable

### Ports i URLs (`_base.cfg`)

| Recurs | Port / URL | Rol |
|--------|------------|-----|
| AMQP | **5672** | MAX publish, maxbunny consume, `./bin/max.rabbit` |
| Management | **15672** | Admin API |
| STOMP TCP | **52613** | `rabbitmq_stomp` |
| Web-STOMP | **15674** | Navegador / widget |
| `[urls] rabbit` | `amqp://…:5672/%2F` | Workers + API |
| `[urls] stomp` | `https://{host}/stomp` | Path públic nginx |

### Nginx (prod per tenant)

| Path | Upstream | Fitxer |
|------|----------|--------|
| `/{instance}/stomp` | `rabbitmq_web_stomp_server:15674` | `config/templates/nginx/max-root-instance.conf.template` |
| Dev Docker | `/{instance}/ws` → `:15674` | `docker/nginx/max-instances/demoupcnet.conf` |

Rewrite prod: nginx elimina prefix tenant abans del proxy STOMP.

### Plugins quarantena (NO portar)

| Paquet | Funció |
|--------|--------|
| `rabbitmq_auth_backend_max` | OAuth STOMP: `POST {oauth}/checktoken`, scope `widgetcli` |
| `rabbitmq-stomp` | STOMP custom Rabbit 3.3.5 |

### Topologia AMQP (`maxcarrot` — referència)

**Exchanges:**

| Exchange | Tipus | Ús |
|----------|-------|-----|
| `conversations` | topic | Xat `{convId}.messages`, `{convId}.notifications` |
| `activity` | topic | Timeline realtime per context (hash) |
| `syncacl` | fanout | ACL Plone → MAX |
| `twitter` | fanout | maxtweety |
| `{username}.publish` | topic | Client STOMP envia |
| `{username}.subscribe` | fanout | Client STOMP rep |

**Queues (maxbunny):**

| Queue | Plugin | Bindings |
|-------|--------|----------|
| `messages` | conversations | `conversations` → `*.messages` |
| `push` | push | `conversations` → `*.notifications`; `activity` → `#` |
| `syncacl` | syncacl | `syncacl` fanout |
| `twitter` | tweety | `twitter` fanout |

### Auth STOMP legacy (semàntica a preservar)

Font: `rabbitmq_auth_backend_max.erl` + `specs/DOMAIN.md` RN-6..RN-11.

**CONNECT headers (widget `max.messaging.js`):**

| Header | Valor |
|--------|-------|
| `login` | `{domain}:{username}` o `{username}` |
| `passcode` | OAuth access token |
| `host` | `/` |
| `heart-beat` | `60000,60000` |

**Validació login:**
- `POST {oauth_server}{domain_path}/checktoken`
- Params: `scope=widgetcli`, `username`, `access_token`
- HTTP 200 → connexió acceptada

**Autorització recursos:**
- **Permès:** exchanges `{username}.publish`, `{username}.subscribe`
- **Permès:** cues temporals `amq.gen*`
- **Denegat:** accés directe a `conversations`, `activity`, etc.

**Cache OAuth MAX:** 60s (`cache.oauth_token.expire` a `max.ini`) — el gateway ha de respectar paritat de revocació (RN-13).

### Fluxos crítics

**Xat (RN-7):**
```
Widget STOMP SEND → user.publish/{convId}.messages
  → queue messages → maxbunny conversations
  → POST MAX /people/{user}/conversations/{id}/messages
  → publish {convId}.notifications → user.subscribe
```

**Activity realtime (RN-11):**
```
POST /activities → Mongo + RabbitNotifications.notify_context_activity
  → exchange activity / {contextHash}
  → bind a user.subscribe (via max.rabbit / bind_user_to_context)
  → widget rep via STOMP subscribe
```

**Push (RN-8):** routing `*.notifications` + `activity` → queue `push` → FCM (feature 6).

**syncacl (RN-10):** fanout `syncacl` → queue `syncacl` → REST MAX (feature 6).

## 4. Objectiu — arquitectura nova

```mermaid
flowchart LR
  subgraph clients [Clients sense canvis]
    W[max.ui5.js STOMP/WS]
  end
  subgraph gateway [WebSocket gateway]
    GW[OAuth checktoken + STOMP shim o WS natiu]
  end
  subgraph bus [Redis]
    R[Pub/Sub o Streams]
  end
  subgraph workers [Celery — feature 6]
    C1[conversations]
    C2[push]
    C3[syncacl]
  end
  subgraph api [max-api — feature 5]
    API[MAX REST v3]
  end
  W -->|/{instance}/stomp o /ws| GW
  GW --> R
  API -->|publish events| R
  R --> C1 & C2 & C3
  C1 -->|POST persist| API
  C2 --> FCM
  C3 --> API
  API --> Mongo[(MongoDB)]
```

### Decisions tancades (PROJECT.md §10)

| Decisió | Implicació spec |
|---------|-----------------|
| No portar plugins Erlang | Gateway valida OAuth; no Rabbit auth backend |
| WebSocket gateway OAuth | Mateixa semàntica login/passcode que STOMP legacy |
| Widget sense canvis | Fase 1: **STOMP-over-WebSocket shim** al gateway (recomanat) |
| Redis + Celery | Substitueix AMQP publish/consume; `./bin/max.rabbit` → job de reconciliació |

## 5. Requisitos funcionales

- **RF-1** — Gateway accepta connexió STOMP amb `login={domain}:{user}` + `passcode={JWT}` i rebutja token invàlid/expirat (checktoken Osiris, scope `widgetcli`).
- **RF-2** — Gateway autoritza només namespaces `{username}.publish` / `{username}.subscribe` (equivalent plugin Erlang).
- **RF-3** — Missatge xat `{convId}.messages` publicat per client arriba a consumidor `conversations` i es persisteix via REST POST (paritat RN-7).
- **RF-4** — Després de persistir missatge, participants reben notificació equivalent a `{convId}.notifications` al canal subscribe (ack STOMP si aplica).
- **RF-5** — `POST /activities` publica event equivalent a exchange `activity` / `{contextHash}` per subscriptors del context (RN-11).
- **RF-6** — Mapatge documentat Rabbit routing key → Redis channel/stream (taula §6).
- **RF-7** — Nginx cutover: `/{instance}/stomp` i/o `/{instance}/ws` apunten al gateway sense canvi d'URL pública per clients.
- **RF-8** — Job post-restore Mongo (`topology-reconcile`) reprodueix efecte `./bin/max.rabbit` (binds user↔context, user↔conversation).
- **RF-9** — Pla retirada Rabbit: criteris per apagar broker legacy després de smoke paritat ≥7 dies staging.
- **RF-10** — Documentar paths `/stomp` vs `/ws` per entorn (dev Docker usa `/ws`; prod template `/stomp`).

## 6. Mapatge Rabbit → Redis (proposta)

| Legacy AMQP | Redis (proposta) | Productor | Consumidor Celery |
|-------------|------------------|-----------|-------------------|
| `{user}.publish` / `{convId}.messages` | `chat:{tenant}:{convId}:in` | Gateway (STOMP shim) | `conversations` |
| `{convId}.notifications` | `chat:{tenant}:{convId}:notify` | API post-persist | Gateway → STOMP subscribe |
| `activity` / `{contextHash}` | `activity:{tenant}:{hash}` | max-api | Gateway → STOMP subscribe |
| `syncacl` fanout | `syncacl:{tenant}` | Hub/Plone adapter | `syncacl` |
| `push` bindings | `push:{tenant}` | API events | `push` (FCM) |
| `tweety_restart` | `twitter:restart` | API/admin | maxtweety (feature 6) |

> **Nota:** l'implementació concreta (Pub/Sub vs Streams, consumer groups) queda per feature 6; aquest spec fixa **equivalència funcional** verificable.

## 7. Contracte gateway ↔ clients (paritat STOMP)

### Subscripcions widget (referència `max.messaging.js`)

| Acció STOMP | Destí legacy | Gateway ha de suportar |
|-------------|--------------|------------------------|
| SUBSCRIBE | `/exchange/{username}.subscribe` | Sí — mateix path o traducció interna |
| SEND | `/exchange/{username}.publish/{routing_key}` | Sí — `{convId}.messages` |
| CONNECT | headers §3 | Sí — checktoken abans d'acceptar |

### Payload wire

Format **MaxCarrot packed JSON** (`maxcarrot` specification) — no canviar estructura fins renovar widget.

## 8. Config keys cutover

| Àrea | Legacy | Nou |
|------|--------|-----|
| Realtime URL | `[urls] stomp`, Hub embed `maxTalkURL` | Gateway URL (mateix path nginx) |
| Bus | `[urls] rabbit`, `max.rabbitmq` | `REDIS_URL` (env gateway + API) |
| OAuth check | `{oauth}/checktoken` | Mateix endpoint (max-auth adapter) |
| Topology sync | `./bin/max.rabbit` | `topology-reconcile` job post-Mongo restore |
| Workers | `config/common.ini` `[rabbitmq] server` | Celery broker = Redis (feature 6) |

## 9. Criterios de aceptación

- [ ] `specs/migrate_messaging/spec.md` complet (aquest document)
- [ ] Decisió documentada: **no portar** `rabbitmq_auth_backend_max` ni `rabbitmq-stomp`
- [ ] Contracte xat OAuth equivalent al legacy (§3 + RF-1, RF-2)
- [ ] Taula mapatge Rabbit→Redis (§6) aprovada per arquitectura
- [ ] Checklist paritat staging (`docs/migrate-messaging-dryrun-checklist.md`)
- [ ] `./init.sh` verd (ratchet)

## 10. Plan de tests (PRE — abans de PRO)

| RF | Prova |
|----|-------|
| RF-1 | CONNECT vàlid JWT → OK; token revocat → refuse (després cache 60s) |
| RF-2 | User A no pot SUBSCRIBE/SEND a namespace de user B |
| RF-3 | SEND missatge → document a Mongo `messages` |
| RF-4 | 2 participants repen notificació post-missatge |
| RF-5 | POST activity context subscrit → event realtime a subscriber |
| RF-7 | curl upgrade WebSocket via nginx `/{instance}/stomp` |
| RF-8 | Post-restore Mongo: `topology-reconcile` → subscriptors activity operatius |
| RF-10 | Widget dev (`/ws`) i prod (`/stomp`) documentats i provats |

### Smoke E2E mínim (pre-cutover PRO)

1. Login OAuth widget → CONNECT STOMP
2. Obrir conversa → enviar missatge → rep ack + notificació altre participant
3. Publicar activity a comunitat subscrita → rep event timeline sense poll
4. Verificar ushare REST xat (sense STOMP) no regressa

Tenant pilot PRE: **`unite`**. Repetir per `abacus`, `enginyersbcn`, `miranza`, `provital`, `xaradpd` abans cutover PRO.

## 11. Seqüència cutover missatgeria

1. Desplegar Redis + gateway PRE darrere nginx path de prova (maxpre)
2. Executar feature 3 restore Mongo PRE + `topology-reconcile`
3. Desplegar Celery workers PRE (feature 6) apuntant Redis
4. Smoke §10 sobre 6 tenants PRE §6.3
5. **Aprovació PRE OK** → cutover nginx PRO: upstream STOMP `:15674` → gateway
6. Monitoritzar 7 dies; apagar Rabbit legacy quan RF-9 OK
7. Rollback: revertir nginx upstream a Rabbit (mongodump + config snapshot pre-cutover)

## 12. Riesgos / preguntas abiertas

- [ ] **Shim STOMP vs WS natiu:** recomanació Fase 1 = shim per zero canvis widget; confirmar amb equip
- [ ] **`/stomp` vs `/ws`:** unificar path públic o mantenir dual per entorn
- [ ] **`max.stomp_server` a GET /info:** wire al gateway o deprecar (Hub embed primari)
- [ ] **syncacl a chandler:** confirmar `plugins=` prod inclou `syncacl` (template `bunny-only` pot omitir-lo)
- [ ] **Latència checktoken:** gateway ha de cachejar com MAX (60s) sense trencar revocació RN-13
- [ ] **Ordre features:** gateway pot prototipar-se abans feature 5 si API legacy Pyramid publica encara a Rabbit (strangler dual-write temporal)

## 13. Referències

- `progress/explore_rabbitmq_workers.md`
- `progress/explore_ui_clients.md`
- `config/templates/rabbitmq.config.template`
- `config/templates/nginx/max-root-instance.conf.template`
- `docs/decision-maxserver-renovacio.html` §5–6
- Codi remot: `UPCnet/max/max/rabbitmq.py`, `UPCnet/maxbunny`, `UPCnet/maxcarrot`, `UPCnet/max.ui5.js/src/max.messaging.js`, `UPCnet/rabbitmq-auth-backend-max`
