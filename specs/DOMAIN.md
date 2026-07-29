# Model de domini — maxserver (MAX stack)

> Regles RN-1..RN-31 validades per negoci; RN-1, RN-2, RN-14, RN-16 i G-C1 confirmades per implementació MVP local abacus (feature 5, 2026-07-02); RN-6, RN-7 i RN-13 (cache gateway) confirmades per stack messaging Redis (feature 4 M1, 2026-07-03); **RN-8 i RN-10** confirmades per max-workers push FCM + syncacl (feature 6, 2026-07-07); RN-6/7 pipeline worker complet MVP local (persist + inbox STOMP + FCM chat); RN-11 parcial (publish OK, push activity FCM OK, delivery STOMP activity pendent topology-reconcile); **RN-18..RN-26** (REST converses widget) confirmades per max-api MVP abacus (feature 8, 2026-07-06); **RN-27..RN-29** (blobs GridFS) confirmades per max-api MVP local abacus + enginyersbcn (feature 7, 2026-07-10); **RN-30..RN-31** (hub-api REST admin `/api/*`, Mongo `hub`, RBAC Manager) confirmades per hub-api MVP local abacus + enginyersbcn (feature 9, 2026-07-10); RN-9/10 matisades (font `/info` Mongo; entrada syncacl hub-api).

- **Spec de projecte:** `[./PROJECT.md](./PROJECT.md)`
- **Última actualització:** 2026-07-29 (feature 13)
- **Mantingut per:** rol `product-owner`

## 1. Glossari


| Terme                                  | Definició                                                                                                                                                                                                                                                                         |
| -------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Instància MAX**                      | Desplegament logic tenant (p.ex. `demoupcnet`); DB Mongo `max_{name}` + `osiris_{name}`                                                                                                                                                                                           |
| **Activity / Activitat**               | Entrada ActivityStreams (post, comentari, like…) en una comunitat                                                                                                                                                                                                                 |
| **Context / Comunitat**                | Espai col·laboratiu amb URL, permisos i subscriptors                                                                                                                                                                                                                              |
| **Conversation**                       | Conversa de xat entre participants; identificada per `_id` (ObjectId); tags `group` (≥3 participants), `single` (1:1 amb un participant absent de subscripció), `archive` (grup amb un sol participant restant); propietari `_owner` (creador inicial, canvia amb transfer) |
| **Permís subscripció conversa**        | ACL embed a `users.talkingIn[].permissions[]`: `read`, `write`, `invite`, `kick`, `unsubscribe`, `subscribe` — governa view, missatges, afegir/expulsar participants i marxar                                                                                                                                                                      |
| **Subscription**                       | Relació usuari→context emmagatzemada com array embed a `users.subscribedTo` (i consultable via `GET /people/{username}/subscriptions`)                                                                                                                                            |
| **Osiris token**                       | JWT OAuth emès per Osiris; scope `widgetcli` per clients MAX                                                                                                                                                                                                                      |
| **Hub domain**                         | Registre ulearnhub que mapa un domini a URLs MAX + OAuth + Plone                                                                                                                                                                                                                  |
| **Hub admin user (Manager)**           | Usuari amb rol admin del **hub**: document `hub.admin_users` (`domain`, `username`, `roles[]`). **Paritat legacy:** normalment el mateix `restricted_user` de `instances.ini` (login consola hub); el rol ve de Mongo, **no** de `X-Oauth-Roles` |
| **Mongo `hub`**                        | Base Mongo del ULearn HUB stack nou: col·leccions `globals`, `domains`, `deployments`, `components`, `admin_users` — font de `GET /info` i REST admin `/api/*` (feature 9)                                                                                                        |
| **Hub REST admin (`/api/*`)**          | API FastAPI `hub-api` per gestió dominis, deployments, components, usuaris hub, exceptions i servei `syncacl`; auth headers `X-Oauth-*` + `checktoken` Osiris del domini                                                                                                         |
| **GridFS (blobs MAX)**                 | Emmagatzematge fitxers dins Mongo `max_{instance}`: buckets `avatars` (fotos usuari, missing-*.png) i `attachments` (adjunts activitat/xat). Ingest des de `var/avatars` + `var/repository` legacy; escriptura nova directa a GridFS (feature 7)                               |
| **BLOBS_SOURCE_DIR**                   | Fallback dev opcional (disc local `data/{tenant}-var/`) per llegir blobs abans d'ingest GridFS; no substitueix GridFS un cop ingerit                                                                                                                                                 |
| **Usuari de servei (service account)** | Compte tècnic per operacions del activity stream; configurat per instància com `restricted_user` + `restricted_user_token` a `config/instances.ini` (chandler). Sense ell el sistema deixa de funcionar.                                                                          |
| **STOMP user exchange**                | Per usuari: `{username}.publish` i `{username}.subscribe` — **legacy:** exchanges RabbitMQ provisionats per `./bin/max.rabbit`; **stack nou:** namespaces STOMP autoritzats pel gateway max-realtime (sense provisioning Rabbit)                                                                 |
| **max-realtime gateway**               | WebSocket STOMP shim (`max-platform/packages/max-realtime`); valida OAuth CONNECT (`login={tenant}:{user}`, `passcode=JWT`); nginx `/{instance}/ws` i `/{instance}/stomp`                                                                                                        |
| **request_id**                         | UUID correlació end-to-end d'una petició HTTP (header `X-Request-ID`); nginx el genera si falta; es propaga a max-api, max-auth, hub-api, max-realtime, max-workers, Redis/Celery i httpx; filtrable a Elasticsearch/Kibana (feature 13) |
| **log_channel**                        | Camp JSON stdout max-workers que substitueix els fichers legacy (`max-workers.log`, `retries.log`, `conversations.log`, `push.log`, `syncacl.log`); valors: `max-workers`, `retries`, `conversations`, `push`, `syncacl` (feature 13) |
| **Hub exception (Mongo)**              | Document 500 persistit a `max_{tenant}.exceptions` o `hub.exceptions` amb `_id` hash SHA1, `request_id`, `traceback`, `raw_request` — paritat legacy Hub admin sense PVC (feature 13) |
| **Redis messaging bus**                | Substitut funcional AMQP/Rabbit per temps real; channels tenant-prefixed (p.ex. `chat:{tenant}:{convId}:in`, `user:{tenant}:{user}:inbox`, `activity:{tenant}:{hash}`) — mapatge complet a [`specs/migrate_messaging/spec.md` §6](./migrate_messaging/spec.md)                  |
| **Activitat destacada (flagged)**      | Activitat marcada com a destacada via `POST /activities/{id}/flag` per usuari amb permís `flag` a la subscripció del context **o** rol Manager; **només** si l'activitat té context. Camp Mongo `flagged` (timestamp). Es mostra al capdamunt del timeline (`sortBy=flagged`) i amb fons gris al widget (`#f2f2f2`). **Distint** de `favorites` (marcador social per usuari) |


## 2. Entitats

### User (Persona)

- **Descripció:** Usuari del sistema MAX amb perfil, subscripcions i converses actives
- **Identificador:** `username` (natural key)
- **Col·lecció Mongo:** `users`
- **Atributs clau:** `displayName`, `following[]`, `subscribedTo[]`, `unsubscribedToPush[]`, `talkingIn[]`, `creator`
- **Relacions:** publica Activities; participa Conversations; subscriu Contexts

Cada element de `subscribedTo[]` inclou metadades del context embed: `hash`, `url`, `displayName`, `tags`, `permissions[]`, `_grants[]`, `_vetos[]`, `notifications` (p.ex. `"comments"`).

`talkingIn[]` conté converses embed amb `id`, `participants[]`, `lastMessage`, `permissions[]`, `_grants[]`, `_vetos[]`, `tags[]` (`group`, `single`, `archive`), `displayName`. És la **font de llista** de converses subscrites (RN-18).

### Context (Comunitat)

- **Descripció:** Comunitat o espai on es publiquen activitats
- **Identificador:** `hash` (URL hash)
- **Col·lecció Mongo:** `contexts`
- **Atributs clau:** `url`, `urlHash`, `permissions`, `tags`
- **Relacions:** té Activities; té Subscribers (via users.subscribedTo)

### Activity (Activitat)

- **Descripció:** Post o acció ActivityStreams en un o més contexts
- **Identificador:** `_id` (ObjectId)
- **Col·lecció Mongo:** `activity`
- **Atributs clau:** `actor`, `verb`, `object`, `contexts[]`, `likes[]`, `favorites[]`, `replies[]` (comentaris embed)
- **Relacions:** pertany a Context(s); té Comments embed a `replies`
- **Operacions propietari/gestor:** esborrar (`DELETE /activities/{id}`)
- **Operacions destacar:** marcar/treure destacada (`POST` / `DELETE /activities/{id}/flag`) — veure RN-16 (permís `flag` o Manager; activitat amb context)
- **Favorite (social):** `POST /activities/{id}/favorites` — marcador per usuari (≠ destacada de comunitat)
- **Límits:** cap límit de mida d'activitat ni fitxers adjunts actualment
- **Emmagatzematge adjunts (stack nou):** fitxers i thumbs a GridFS bucket `attachments` dins `max_{instance}` (RN-27, RN-29); ingest des de `var/repository` legacy

### Comment (Comentari)

- **Descripció:** Comentari d'activitat
- **Emmagatzematge principal:** embed a `activity.replies[]`
- **Endpoints addicionals de consulta:**
  - `GET /activities/{activity}/comments` — Activity comments
  - `GET /activities/{activity}/comments/{comment}` — Activity comment
  - `GET /activities/comments` — Comments (global)
  - `GET /contexts/{hash}/comments` — Context comments
  - `GET /people/{username}/comments` — User comments

### Conversation / Message (Xat)

- **Descripció:** Conversa i missatges de xat (REST gestió + STOMP temps real)
- **Col·leccions:** `conversations`, `messages`
- **Identificador conversa:** `_id` (ObjectId) — `id` a l'API
- **Atributs clau conversa:** `participants[]` (`{username, displayName, objectType:'person'}`), `tags[]`, `displayName`, `permissions`, `_owner`, `_creator`, `published`
- **Tags conversa:** `group` (≥3 participants en crear), `single` (1:1 amb participant sense subscripció), `archive` (grup amb un sol participant restant després de leave/kick)
- **Límit participants:** `CONVERSATION_PARTICIPANTS_LIMIT = 200`
- **Relacions:** participants a `conversations.participants`; missatges link per `contexts.id`; subscripció/resum embed a `users.talkingIn[]`
- **Operacions REST v3 (widget):** llista, crear 1:1/grup, detall, historial, missatge, rename, delete, transfer owner, add/kick/leave participant, vista subscripció — veure RN-18..RN-26

### OAuth Token (Osiris)

- **Descripció:** Token JWT emès per autenticació clients
- **Col·lecció Mongo:** `osiris_*/tokens`
- **Atributs clau:** `token`, `username`, `scope`, `issued_at`, `expire_time`
- **Revocació:** Osiris `POST /revoke` — veure RN-13..15
- **TTL configuració:** `osiris.jwt.expiry` (segons; `0` = sense caducitat). **Decisió:** mantenir `0` com avui; modificable via `customizeme.cfg` → `[osiris-config] expiry` quan calgui

### Usuari de servei (per instància)

- **Descripció:** Token JWT permanent per operacions de fons del activity stream (widget embed, sync intern)
- **Configuració:** `config/instances.ini` a chandler — secció per instància
- **Atributs:** `restricted_user`, `restricted_user_token`, `server`, `language`


| Instància                                                                                      | `restricted_user` |
| ---------------------------------------------------------------------------------------------- | ----------------- |
| demoupcnet, unite, nanomol, abacus, generali, provital, blanquerna, enginyersbcn, evca, apdcat | `restricted`      |
| medichem                                                                                       | `srv_ushare`      |
| aspb                                                                                           | `intranet`        |


### Push Token

- **Descripció:** Device token per notificacions mòbils (FCM/APNs)
- **Col·lecció Mongo:** `tokens` (a DB max_*)
- **Nota:** **Distint** dels tokens OAuth Osiris

### Hub domain config (`/info`)

- **Descripció:** Mapatge domini client → URLs MAX, Plone i estils per ushare
- **Font prod:** `https://hub.ulearn.upcnet.es/info`
- **Stack nou (hub-api, feature 9):** projecció Mongo `hub.domains` + `hub.globals` → JSON **flat** (globals + claus domini a arrel); fallback seed `hub-info.json` si Mongo buit
- **Camps clau per domini actiu:** `max_server_url`, `plone_server_url`, `plone_catalog_path`, `styles` (styles defer MVP feature 9)
- **Dominis obsolets** (excloure migració): `upc-test`, `upc`, `upcnet`, `ithinkupc`

### Hub admin user (`hub.admin_users`)

- **Descripció:** RBAC admin consola/API hub — **no** és persona MAX (`users` a `max_{instance}`)
- **Identificador:** parell `(domain, username)` — índex únic Mongo
- **Col·lecció Mongo:** `hub.admin_users`
- **Atributs clau:** `domain`, `username`, `roles[]` (p.ex. `["Manager"]`; API legacy retorna `{role, active}`)
- **Relacions:** autoritza mutacions `/api/*` (RN-30); independent de `restricted_user` (RN-14/15)
- **Operacions REST:** `GET/POST /api/users`, `PUT/DELETE /api/users/{domain}/{username}/roles/{role}` — només Manager hub

### Hub deployment / component

- **Descripció:** Infraestructura registrada al hub (clusters MAX, OAuth, LDAP, Mongo…) per resoldre URLs i serveis per domini
- **Col·leccions Mongo:** `hub.deployments`, `hub.components`
- **Identificador component:** `{deployment}/{type}:{name}` (p.ex. `production/maxserver:abacus`)
- **Relacions:** dominis referencien components via `component_refs[]`; `assign_component` usa `deployment` del `component_id` (no hardcode `test`)

## 3. Estats i transicions

### Activity


| Estat / operació        | Descripció                                    | Notes                                                                                                                                                                                                                                                             |
| ----------------------- | --------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **visible**             | Activitat visible al timeline de la comunitat | Estat per defecte; sempre visible mentre no s'esborri                                                                                                                                                                                                             |
| **deleted**             | Esborrada pel propietari                      | Via `DELETE /activities/{id}`                                                                                                                                                                                                                                     |
| **destacada (flagged)** | Marcada com a destacada (permís `flag` o Manager; només amb context) | Via `POST /activities/{id}/flag` → camp `flagged` (datetime). Al widget: fons gris `#f2f2f2` (classe `maxui-flagged`) i apareix al capdamunt quan s'ordena per destacades (`sortBy=flagged` / `sort_strategy=flagged`). Desmarcar: `DELETE /activities/{id}/flag` |


No hi ha workflow de moderació (`flagged` **no** és moderació — és «destacar» una entrada).

### Conversation (tags)

| Tag / estat | Descripció | Transició típica |
| ----------- | ---------- | ---------------- |
| **sense tag** (1:1 actiu) | Dos participants subscrits | Per defecte en crear parell ≤2 |
| **`group`** | Conversa grupal (≥3 participants en crear) | `POST /conversations` amb ≥3 participants |
| **`single`** | 1:1 amb un participant sense subscripció | Després de leave/kick quan queden 2 participants i no és `group` |
| **`archive`** | Grup amb un sol participant restant | Després de leave/kick en grup quan queda 1 participant |

Conversa amb tag `archive` **no accepta nous missatges** (`add_message` bloquejat). Tag `single`: un nou missatge re-subscriu participants absents i treu `single` (RN-21).

## 4. Regles de negoci

- **RN-1 (validada)** — Tots els clients MAX han d'usar scope OAuth `widgetcli`; MAX rebutja altres scopes abans de `checktoken` (403 si scope ≠ `widgetcli`). Legacy: `MaxAuthenticationPolicy.allowed_scopes`. **Stack nou (max-api):** `require_oauth` — confirmat MVP abacus (feature 5).
- **RN-2 (validada, matisada)** — Cada petició MAX autenticada valida el token cridant Osiris `POST /checktoken`. MAX **cacheja el resultat 60 segons** en memòria (legacy: Beaker `cache_region('oauth_token')`; config `cache.oauth_token.expire = 60` a `config/max.ini`; stack nou max-api: cache en memòria TTL configurable, default 60s; **max-realtime gateway:** `_token_cache` + `OAUTH_CACHE_TTL_SECONDS=60` a CONNECT STOMP). No és cache d'Osiris — és cache del client MAX/gateway per no repetir la crida HTTP a cada request dins la finestra de 60s. **Confirmat MVP abacus (feature 5) i gateway messaging (feature 4).**
- **RN-3 (validada, matisada)** — Subscripcions a comunitats s'emmagatzemen com arrays embed dins `users.subscribedTo[]` (amb `permissions`, `_grants`, `_vetos`, `notifications`). Consultables via `GET /people/{username}/subscriptions`. Converses actives embed a `users.talkingIn[]` (amb `permissions[]`, `lastMessage`, `tags`, `participants`). Push desactivat per context a `users.unsubscribedToPush[]`. **Tota operació d'escriptura de conversa** (create, missatge, leave/kick, add participant, rename, delete) **ha de sincronitzar** `talkingIn[]` dels usuaris afectats (RN-26). **Confirmat max-api MVP abacus (feature 8).**
- **RN-4 (validada, matisada)** — Comentaris d'activitat s'emmagatzemen principalment embed a `activity.replies[]`, però també existen endpoints REST independents per consultar-los (global, per activitat, per context, per usuari — veure §2 Comment).
- **RN-5 (validada)** — Osiris reutilitza token existent per mateix `username`+`scope` si encara vàlid (`osiris/authorization.py` → `storage.retrieve`).
- **RN-6 (validada, matisada)** — Connexió STOMP requereix `login={tenant}:{username}` (o `{username}`) i `passcode={JWT}`; validació via Osiris `POST /checktoken`, scope `widgetcli`, abans d'acceptar sessió. **Legacy (Rabbit):** exchanges `{username}.publish` / `{username}.subscribe` es creen en crear usuari (`POST /people`, `notifications=true` per defecte) o registre amb `notifications=true`; `./bin/max.rabbit` regenera topologia des de Mongo (`subscribedTo`, `talkingIn`, `contexts`). **Stack nou (max-realtime, feature 4):** sense provisioning Rabbit; gateway autoritza només namespaces STOMP `{username}.publish` / `{username}.subscribe` (equivalent plugin Erlang); tenant del path WebSocket `/{instance}/ws|stomp` ha de coincidir amb prefix login (`parse_login` → rebutja mismatch). **Confirmat MVP local M1 (2026-07-03).**
- **RN-7 (validada, matisada)** — Missatges xat es persisteixen a MAX via REST POST. **Legacy:** maxbunny plugin `conversations` consumeix cua `messages` (exchange `conversations`). **Stack nou (max-realtime + max-workers):** STOMP SEND → Redis `chat:{tenant}:{convId}:in` → worker `persist_message` → `POST /people/{sender}/conversations/{id}/messages` (usuari de servei, RN-14/15) → **dos notificacions paral·leles:** (1) Redis `user:{tenant}:{user}:inbox` → gateway STOMP MESSAGE a `{username}.subscribe`; (2) Redis `chat:{tenant}:{convId}:notify` → Celery `notify_chat` → push FCM (RN-8). **REST directe widget:** `POST /conversations/{id}/messages` (complement STOMP); bloquejat si tag `archive`; tag `single` re-subscriu absents i treu tag (RN-21). **Confirmat MVP local:** pipeline worker complet abacus (feature 4 M1 + feature 6) + REST paritat (feature 8).
- **RN-8 (validada, matisada)** — Notificacions push mòbil via Firebase FCM. **Legacy:** routing keys `*.notifications` + exchange `activity` → cua `push` → maxbunny `push`. **Stack nou (max-workers, feature 6):** listener Redis unificat (`redis_listener.py`) amb aïllament tenant (`_tenant_matches`); **xat:** després de `persist_message`, `publish_chat_notify` publica a `chat:{tenant}:{convId}:notify` → Celery `notify_chat` → `GET /conversations/{id}/tokens` → FCM (exclou remitent excepte hashtag `#pushdebug` al cos del missatge); **activitat:** `activity:{tenant}:{hash}` → Celery `notify_activity` → `GET /contexts/{hash}/tokens` (respecta `users.unsubscribedToPush[]`, RN-3) → FCM. Credencial Firebase via `cloudapis.ini` / `firebase_file_path`; sense credencial → skip silenciós. **Confirmat MVP local abacus (feature 6).** maxtweety (`twitter:*`) fora abast MVP (RF-8 feature 6 deferit).
- **RN-9 (validada, matisada)** — ulearnhub resol domini client via `/info` i proporciona `max_server_url`, `plone_server_url`, `plone_catalog_path` i estils per instància. **Legacy:** ZODB everdell. **Stack nou (hub-api, feature 9):** `GET /info` projecta Mongo `hub` (globals + dominis actius, JSON flat paritat prod); dominis obsolets (`upc-test`, `upc`, `upcnet`, `ithinkupc`) **exclosos**; fallback seed JSON si Mongo buit. **Confirmat MVP local abacus + enginyersbcn (feature 9).**
- **RN-10 (validada, matisada)** — syncacl sincronitza permisos/subscripcions MAX. S'envia des d'ulearnhub **i també des de Plone** quan es modifiquen permisos d'usuaris a comunitats. **Legacy:** fanout exchange `syncacl` → cua `syncacl` → maxbunny `syncacl` → REST MAX. **Stack nou (max-workers + max-api, feature 6):** Redis `syncacl:{tenant}:{domain}` → Celery `process_acl` (ordre: subscribe → unsubscribe → revoke → grant; hash SHA1 context) → REST max-api via `context_acl.py` (`POST/DELETE /contexts/{hash}/subscriptions`, `POST/DELETE /contexts/{hash}/permissions`); si subscribe retorna 404 usuari → `POST /people` crea persona; autenticació endpoints workers-support: `_require_service_or_manager` (usuari de servei o Manager MAX). Reintentos Celery `max_retries=3` + backoff exponencial. **Entrada hub-api (feature 9):** `POST /api/domains/{domain}/services/syncacl` publica a Redis `syncacl:{domain}` (sense Rabbit/AMQP); auth `require_authenticated` (token vàlid, **sense** Manager hub obligatori — paritat legacy `execute_service`); MVP local subscribe+grant per `acl.users` (expansió LDAP grups i unsubscribe/revoke defer). **Confirmat MVP local abacus (feature 6 + feature 9).** Smoke PRE syncacl deferit ops (patró feature 5).
- **RN-11 (validada, matisada, parcial stack nou)** — Timeline es carrega via REST. **També** es notifica en temps real noves entrades al activity stream de comunitat via WebSocket/STOMP. **Legacy:** MAX publica a exchange `activity` (`notify_context_activity`); binds per context via `./bin/max.rabbit` / `users.subscribedTo[]`; clients subscrits a `{username}.subscribe` reben l'actualització. **Stack nou (feature 4 + 6):** `POST /activities` publica a Redis `activity:{tenant}:{context_hash}` (max-api `publish_activity_event`); **push FCM** activitat via `notify_activity` (RN-8, feature 6); **delivery STOMP** als subscriptors del context **pendent** `topology-reconcile` (migrate_messaging RF-8) — el gateway **no** obre feed `activity:{tenant}:*` (sense filtrat per `subscribedTo[]`; requisit seguretat G-C1). STOMP s'usa per xat; activity realtime STOMP complet → job `topology-reconcile` post-restore Mongo.
- **RN-12 (validada)** — ushare usa password grant OAuth contra Osiris després de resoldre `max.oauth_server` via MAX `/info`.
- **RN-13 (validada)** — Cal poder **revocar tokens OAuth** d'usuaris normals i forçar re-autenticació (Osiris `POST /revoke`).
- **RN-14 (validada)** — El token de l'**usuari de servei** (`restricted_user`) **no es pot revocar** — sense ell el activity stream i operacions de fons deixen de funcionar. **Stack nou (max-auth):** `revoke_token()` retorna `False` sense esborrar el token si `username == restricted_user` de la instància — confirmat MVP abacus (feature 5).
- **RN-15 (validada)** — El nom de l'usuari de servei **varia per instància** (`restricted`, `srv_ushare`, `intranet` — veure taula §2).
- **RN-16 (validada)** — Marcar una activitat com a **destacada** (`POST /activities/{id}/flag`) requereix: (1) l'activitat té **almenys un context** (`contexts[]` no buit); (2) l'usuari té permís `flag` a la subscripció del context **o** rol **Manager** (col·lecció `security`). El propietari sense permís `flag` ni rol Manager **no pot** destacar (paritat legacy). Les destacades es visualitzen **al capdamunt** del activity stream (ordenació `flagged`) i amb **fons gris** al widget per distingir-les. No hi ha límit de mida d'activitat ni fitxers adjunts. **Confirmat MVP abacus (feature 5):** `can_flag_activity()`.
- **RN-17 (validada)** — Tokens OAuth **sense caducitat** (`osiris.jwt.expiry = 0` a `customizeme.cfg`); vàlids fins revocació manual. Modificable quan calgui canviant `expiry` al config.
- **G-C1 (validada per implementació MVP abacus)** — L'endpoint Osiris `POST /token-bypass` (emissió de token sense password grant, p.ex. service account) només és accessible des d'**IPs autoritzades**: nginx `allow/deny` (`deploy/nginx/conf.d/max-auth.conf`) **i** validació aplicació max-auth via `TOKEN_BYPASS_ALLOWED_IPS` (CSV IPs/CIDR). Peticions des d'IP no autoritzada → 403. Detall ops: [`docs/migrate-apps-dryrun-checklist.md` §2](../docs/migrate-apps-dryrun-checklist.md).
- **RN-18 (validada, feature 8)** — `GET /conversations` retorna converses subscrites de l'actor: intersecció `users.talkingIn[].id` ∩ `conversations` on `participants.username` inclou l'actor (filtra 1:1 arxivades fora de subscripció). Cada element = `getInfo(actor)` amb `realDisplayName`, `lastMessage`, `messages=0`. Ordenació desc per `lastMessage.published`. Sense converses → `[]`.
- **RN-19 (validada, feature 8)** — `POST /conversations` (crear conversa + primer missatge): 2 participants sense tag `group` → reutilitza parell existent (`participants.$size:2`, `$all` usernames, tags not `group`); ≥3 participants → nova conversa amb `tags:['group']`; ≤2 → `tags:[]`. Grup nou: owner rep permisos `invite`, `kick`; **pierde** `unsubscribe`. Si conversa existent té tag `single` i participant sense subscripció → `addSubscription` + treu `single`. Validacions: participants no buit/duplicats, actor dins participants (llevat Manager — defer G-6). Rollback: si insert missatge falla → esborra conversa creada.
- **RN-20 (validada, feature 8)** — `realDisplayName` (detall i llista): si conversa **no** té tag `group` → `displayName` de l'**altre** participant; si `group` → `displayName` emmagatzemat a la conversa.
- **RN-21 (validada, feature 8)** — Historial missatges `GET /conversations/{id}/messages`: paginació `limit` (default 10), `after`, `before` (ObjectId, mútua exclusió); ordre cronològic asc; header `X-Has-Remaining-Items: 1` si n'hi ha més. `POST /conversations/{id}/messages` requereix permís `write` a subscripció i conversa **sense** tag `archive`. Tag `single`: nou missatge re-subscriu participants absents i treu tag `single`.
- **RN-22 (validada, feature 8)** — Operacions només **owner** (`_owner`): rename grup (`PUT /conversations/{id}` amb `displayName`), esborrar conversa (`DELETE /conversations/{id}` → 204, elimina subscripcions i missatges). No-owner → 403. **Excepció Manager** (`modify_conversation`, `delete_conversation`) defer MVP (G-6).
- **RN-23 (validada, feature 8)** — Transferir propietari (`PUT /conversations/{id}/owner`, body `{actor:{username}}`): només owner actual; nou owner ha de ser participant **subscrit**. Side effects permisos subscripció: nou owner rep `invite`, `kick`, revoca `unsubscribe`; antic owner revoca `invite`/`kick`, concedeix `unsubscribe`.
- **RN-24 (validada, feature 8)** — Afegir participant (`POST /people/{username}/conversations/{id}`): **només** converses amb tag `group`; requereix permís `invite` (owner grup). Màxim **200** participants (`CONVERSATION_PARTICIPANTS_LIMIT`); 403 si 1:1, plena, o sense invite. Si ja membre → 200 (última activity subscribe). Treu tag `archive` si present. Crea activity `subscribe` per participant nou.
- **RN-25 (validada, feature 8)** — Marxar o expulsar (`DELETE /people/{username}/conversations/{id}`): **leave** (self) — OAuth user = path user + permís `unsubscribe`; **kick** (owner) — OAuth user ≠ path user + permís `kick`. Restriccions: owner grup **no pot** marxar sense transferir (403); owner **no pot** kick en 1:1 (403). Després de treure subscripció (`_after_subscription_remove`): grup ≥2 restants → treu actor de `participants[]`; 2 restants no-grup → tag `single`; 1 restant en grup → tag `archive`; actualitza `talkingIn` dels restants.
- **RN-26 (validada, feature 8)** — Coherència embed: tota operació d'escriptura de conversa (POST conversa, POST missatge ambdós paths, leave/kick, add participant, PUT displayName, delete, transfer) actualitza `users.talkingIn[]` (`participants`, `lastMessage`, `displayName`, `tags`, `permissions`) per usuaris afectats. Inclou path worker STOMP `POST /people/{sender}/conversations/{id}/messages` (RN-14/15 service user).
- **RN-27 (validada, feature 7)** — Blobs per instància MAX consolidats a **GridFS** dins `max_{instance}`: bucket `avatars` (fotos `people/{size}/{2c}/{username}`, `missing-*.png`) i bucket `attachments` (adjunts activitat i xat, clau shard legacy `xx/xx/.../id`). Dades històriques: ingest des de `var/avatars` + `var/repository` (rsync legacy); script idempotent per clau + MD5. **Escriptura nova** (POST avatar, POST adjunt activitat/missatge) va **directament a GridFS** — sense `FILE_REPOSITORY` al stack nou local. Cutover PRE/PRO i eliminació rsync `copy-files.sh`: ops (feature 3), no bloqueja MVP local.
- **RN-28 (validada, feature 7)** — `GET /{instance}/people/{username}/avatar` (+ `/large`, `/mini`) és endpoint **públic** sense OAuth obligatori per defecte (`AVATAR_GET_REQUIRES_AUTH=false`) — paritat legacy nginx/widget `<img src>`. POST avatar requereix OAuth (`modify_avatar`). Privacitat GET autenticat: flag servidor preparat; canvi clients en feature futura.
- **RN-29 (validada, feature 7)** — Cadena lectura adjunts activitat/missatge (stack nou): (1) GridFS `attachments`; (2) fallback `BLOBS_SOURCE_DIR/repository` només dev abans d'ingest; (3) 404. Thumbnail `.thumb`: generat en escriptura o ingerit; si falta thumb legacy, generació des de imatge completa (paritat feature 7).
- **RN-30 (validada, feature 9)** — Rol **Manager** del hub (per domini, `hub.admin_users`) s'atorga explícitament a Mongo; headers `X-Oauth-Roles` **ignorats**. **Paritat legacy:** seed local = `restricted_user` de `config/instances.ini` per domini (`restricted`, `srv_ushare`, `intranet`, … — veure §2). El mateix compte pot ser usuari de servei MAX (RN-14/15) **i** Manager hub; sense entrada `admin_users` → **403** en mutacions admin malgrat token OAuth vàlid.
- **RN-31 (validada, feature 9)** — REST admin hub `/api/*` exigeix headers `X-Oauth-Username`, `X-Oauth-Token`, `X-Oauth-Domain`, `X-Oauth-Scope` (default `widgetcli` si absent). Validació `POST {oauth_server}/checktoken` del domini (scope `widgetcli` rebutjat abans de checktoken si ≠, RN-1; cache 60s, RN-2). Dominio desconegut o sense `oauth_server` configurat → **401**. CRUD dominis, usuaris hub, deployments, components, exceptions → **Manager** hub requerit (**403** sense ell). `POST /api/domains/{domain}/services/syncacl` → només token vàlid (RN-10). `syncldapgroup` sense LDAP local → **501** defer. **Sense dependència AMQP/Rabbit** a hub-api. **Confirmat MVP local abacus + enginyersbcn (feature 9).**
- **RN-32 (validada, feature 13)** — Cada petició HTTP al stack nou porta un **`request_id`** únic (header `X-Request-ID`; nginx el genera si el client no l'envia). Tots els serveis Python del camí (max-api, max-auth, hub-api, max-realtime, max-workers), nginx access log JSON, payloads Redis/Celery i crides httpx max-workers→max-api **inclouen el mateix `request_id`** — permet reconstruir la traza completa d'una petició a Elasticsearch/Kibana amb una sola query.
- **RN-33 (validada, feature 13)** — Logs max-workers s'emeten a **stdout JSON** amb camp **`log_channel`** — paritat funcional dels cinc fichers legacy chandler: `max-workers`, `retries`, `conversations`, `push`, `syncacl`. Ops filtra per `service:max-workers AND log_channel:<canal>` (equivalent `tail conversations.log`).
- **RN-34 (validada, feature 13)** — Errors 500 persistits per Hub admin a Mongo **`max_{tenant}.exceptions`** i **`hub.exceptions`** inclouen **`request_id`** quan existeix al context de la petició. `_id` = hash SHA1 del traceback+route. **Sense volums de log** nginx/workers al host — excepcions són producte Hub, no pipeline SO.

## 5. Fluxos de domini

### Publicar activitat (widget)

1. Usuari obté JWT via Osiris (`POST /token`, scope `widgetcli`)
2. Widget crida MAX `POST /activities` amb headers OAuth
3. MAX persisteix a Mongo `activity` + publica event temps real (legacy: exchange `activity`; stack nou: Redis `activity:{tenant}:{hash}` — delivery STOMP subscriptors pendent topology-reconcile) + push FCM via `notify_activity` (RN-8, feature 6) si cal
4. Timeline es llegeix via REST; subscriptors reben actualització via WebSocket/STOMP quan topologia activity està reconciliada

### Xat en temps real

1. Client connecta via STOMP-over-WebSocket: legacy Rabbit `:15674` o **stack nou** max-realtime (`/{instance}/ws` dev, `/{instance}/stomp` prod) amb `login={tenant}:{user}` + `passcode=JWT`
2. Gateway valida token (checktoken, cache 60s) i autoritza namespace `{username}.publish`
3. Client publica missatge STOMP SEND → `{convId}.messages`
4. **Legacy:** cua `messages` → maxbunny `conversations` → REST POST. **Stack nou:** Redis `chat:{tenant}:{convId}:in` → max-workers `persist_message` → REST POST (`/people/{sender}/conversations/{id}/messages`)
5. Notify participants STOMP: legacy exchange `{convId}.notifications` → `{username}.subscribe`; stack nou Redis `user:{tenant}:{user}:inbox` → gateway STOMP MESSAGE
6. Push FCM si cal: legacy maxbunny `push`; stack nou `publish_chat_notify` → `chat:{tenant}:{convId}:notify` → `notify_chat` → FCM (RN-8, feature 6)

### Gestió converses REST (widget modal)

1. Widget obté JWT OAuth (`widgetcli`, RN-1) i crida `GET /conversations` → llista subscrita (RN-18)
2. Crear 1:1/grup: `POST /conversations` amb participants + missatge (RN-19); dedup parell o tag `group`
3. Modal «Información del chat»: detall `GET /conversations/{id}` (RN-20), historial `GET .../messages` (RN-21), rename/delete/transfer owner (RN-22, RN-23)
4. Participants: owner afegeix `POST /people/{u}/conversations/{id}` (RN-24); leave/kick `DELETE` mateixa ruta (RN-25); tags `single`/`archive` segons participants restants
5. Missatge REST alternatiu a STOMP: `POST /conversations/{id}/messages` (RN-21); worker STOMP usa `POST /people/{sender}/conversations/{id}/messages` (RN-7, RN-26)
6. Totes les operacions d'escriptura sincronitzen `users.talkingIn[]` (RN-3, RN-26)

### Sync ACL Plone → MAX

1. Plone, ulearnhub o **hub-api** envia syncacl en modificar permisos d'usuaris a comunitats
2. **Legacy:** publica a fanout exchange `syncacl`. **Stack nou:** Redis `syncacl:{tenant}:{domain}` — entrada hub-api: `POST /api/domains/{domain}/services/syncacl` (auth token, sense Manager hub; RN-10, RN-31)
3. Worker `process_acl` (Celery max-workers) executa subscribe/unsubscribe/grant/revoke via REST max-api `context_acl` (RN-10, feature 6)

### Admin hub REST (consola / ops)

1. Operador obté JWT OAuth (`widgetcli`, RN-1) contra Osiris del domini pilot
2. Crida hub-api amb headers `X-Oauth-*` — p.ex. `GET /api/domains/{domain}` (requereix Manager hub, RN-30/31)
3. Gestió RBAC: `GET/POST /api/users`, assignar/treure rol Manager per `(domain, username)` a Mongo `hub.admin_users`
4. Gestió infra: dominis, deployments, components (`GET/POST /api/domains`, `/api/deployments`, …) — només Manager hub
5. Consola per domini (activities, users MAX, contexts) crida **max-api** directament — feature 10 UI; feature 9 només backend hub

### Login app mòbil (ushare)

1. App consulta ulearnhub `/info` per domini → `max_server_url`, `plone_server_url`, `plone_catalog_path`
2. App llegeix MAX `/info` → `max.oauth_server`
3. App `POST /token` Osiris amb credencials usuari
4. App usa headers OAuth per MAX REST + registra push token a MAX `/tokens`

## 6. Excepcions i casos límit

- Token OAuth expirat → 401; client ha de re-autenticar (avui `osiris.jwt.expiry=0` → tokens sense caducitat automàtica)
- Revocació massiva de tokens → **excloure** usuari de servei de la política (RN-14)
- Cache checktoken MAX/gateway (60s) → revocació pot trigar fins a 60s a fer efecte en peticions MAX i connexions STOMP (finestra cache; paritat RN-2/RN-13 — confirmat max-realtime feature 4)
- Aïllament multi-tenant messaging Redis: prefix `{tenant}` a channels (`user:{tenant}:{user}:inbox`, `chat:{tenant}:{convId}:in`); login STOMP ha de coincidir amb path WebSocket — verificat dual tenant abacus + enginyersbcn (feature 4)
- Activity realtime stack nou: gateway **no** fa `psubscribe activity:{tenant}:*` fins `topology-reconcile` (migrate_messaging RF-8) — clients no reben events activity per STOMP en M1; push FCM activitat **sí** actiu via `notify_activity` (feature 6, RN-8)
- Worker Redis listener: `_tenant_matches` obligatori als quatre patrons (`chat:*:in`, `chat:*:notify`, `activity:*`, `syncacl:*`) — rebutja mismatch tenant/domain (feature 6)
- maxtweety (`twitter:*`, RF-8 feature 6): fora abast MVP local — feature futura o actualitzar acceptance si permaneix exclòs
- Smoke PRE push FCM + syncacl (feature 6 §10): deferit ops abans cutover PRO (patró features 4/5)
- `/token-bypass` Osiris — **G-C1:** només IPs autoritzades (nginx + `TOKEN_BYPASS_ALLOWED_IPS` max-auth); validat MVP local abacus; ajustar IPs reals a PRE/PRO (veure checklist §2)
- Instància multi-tenant: URLs nginx per path `/{instance}/…`
- Dades embed Mongo: migració requereix dump complet per document, no export SQL
- Push vs OAuth tokens: col·leccions diferents — no barrejar en migració
- Hub `/info`: dominis `upc-test`, `upc`, `upcnet`, `ithinkupc` obsolets — no migrar (RN-9, feature 9)
- Hub Manager: seed `hub.admin_users` amb `restricted_user` de chandler/instances.ini per domini (RN-30); no confiar en headers OAuth per rols
- Hub-api syncacl MVP: només subscribe+grant per `acl.users`; grups LDAP i unsubscribe/revoke defer (feature 9); `syncldapgroup` → 501 sense LDAP
- Hub `/info` stack nou: camp `styles` per domini defer MVP feature 9 (PO-C8)
- Resolució dinàmica `oauth_server` via `GET {max_server}/info` + cache 5 min defer MVP — seed local usa `oauth_server_url` denormalitzat
- Sense límit de mida d'activitat ni fitxers adjunts actualment (RN-16); emmagatzematge blobs stack nou: GridFS (RN-27)
- **REST converses MVP (feature 8):** `is_allowed_to_see` (visibilitat restringida entre usuaris en create/join) **no replicat** — create/join accepten qualsevol usuari existent; confirmar abans PRE si privacitat cross-user és requisit
- **REST converses MVP:** bypass **Manager** (`add_conversation_for_others`, kick/leave com Manager) **deferit** (G-6) — només paritat usuari normal
- Conversa tag `archive`: no accepta missatges nous (RN-21); reactivació via add participant (treu `archive`, RN-24) o tag `single` + rejoin (RN-19, RN-21)
- Contract smoke RF-13 i manual curl/widget M-0..M-14: deferits ops PRE (patró feature 5); lògica domini validada per tests unitaris max-api

## 7. Preguntes obertes

*(Cap — RN-1..RN-34 validades; excepcions MVP documentades §6.)*

### 7.0.6 Hub admin (features 9–11)

Migració **completa** de `src/ulearnhub` + `src/hubclient` al stack nou (`max-platform`), no convivència legacy:

| Feature | Què | Estat domini |
|---------|-----|--------------|
| **9** `migrate_hub_api_admin` | REST `/api/domains`, `/api/users`, `/api/deployments`, … + Mongo `hub` + auth Manager + syncacl→Redis/workers | **Tancat MVP local** — RN-30, RN-31; RN-9/10 matisades (2026-07-10) |
| **10** `migrate_hub_admin_ui` | Consola ULearn HUB Angular 20 (admin + dominio: activities, users, contexts, API tester) | **Tancat MVP local** (2026-07-14) |
| **11** `migrate_hubclient` | Client Python `MaxClient.from_hub_domain` → hub-api | **Tancat MVP local** (2026-07-14) |

La consola per domini crida sobretot **max-api** (ja migrat); el hub aporta login, RBAC admin i shell UI.

Feature 5 va lliurar `GET /info` Fase B; feature 9 completa backend admin. Inventari: `progress/explore_hub_migration.md`.

### 7.0.7 Smoke PRE logging (feature 13 — deferit ops)

Execució `./scripts/smoke-logging.sh` contra stack PRE desplegat + query Kibana `request_id:"<uuid>"` pendent d'ops abans cutover PRO (decisió humana 2026-07-29; patró features 4–12). MVP local tancat — RN-32..RN-34 confirmades per tests + smoke script local.

### 7.0 Smoke PRE (feature 5 — deferit ops)

Execució del smoke OAuth + API + widget embed en entorn **PRE** pendent d'ops (decisió humana 2026-06-29; patró feature 3). Checklist: [`docs/migrate-apps-dryrun-checklist.md` §3](../docs/migrate-apps-dryrun-checklist.md). MVP local abacus tancat sense bloquejar el domini.

### 7.0.1 Smoke PRE messaging (feature 4 — deferit ops)

Execució smoke STOMP/WebSocket + Redis + paritat xat/activity en entorn **PRE** pendent d'ops (decisió humana 2026-07-03; patró feature 5). Checklist: [`docs/migrate-messaging-dryrun-checklist.md` §10](../docs/migrate-messaging-dryrun-checklist.md) (pendent crear). Delivery STOMP activity (`topology-reconcile`, migrate_messaging RF-8) i contract tests E2E messaging **fora abast M1** — push FCM cobert per feature 6 (RN-8).

### 7.0.2 Activity delivery STOMP stack nou (migrate_messaging RF-8 — pendent)

Filtrat delivery activity per `users.subscribedTo[]` (paritat `./bin/max.rabbit`) requereix job `topology-reconcile` post-restore Mongo abans d'obrir feed STOMP activity al gateway. Fins llavors: publish API OK, push FCM activitat OK (feature 6, RN-8), delivery STOMP desactivada (G-C1).

### 7.0.5 Smoke PRE workers (feature 6 — deferit ops)

Execució smoke push FCM (credencial Firebase staging) + syncacl simulat en tenant pilot (`unite`/`abacus`) pendent d'ops abans cutover PRO (decisió humana 2026-07-07; patró features 4/5). Checklist: `progress/manual_006-migrate_workers_plan.md`. MVP local abacus tancat sense bloquejar domini RN-8/RN-10.

### 7.0.3 Smoke PRE converses REST (feature 8 — deferit ops)

Execució manual curl M-0..M-14 + contract `test_conversations_abacus.py` + widget modal abacus pendent sign-off humà/ops (decisió 2026-07-06; patró feature 5 PRE). Checklist: [`progress/manual_migrate_conversations_rest.md`](../progress/manual_migrate_conversations_rest.md). No bloqueja domini RN-18..RN-26.

### 7.0.4 Decisions MVP converses (G-1, G-6 — obertes ops)

- **G-1:** Subset tests legacy «delete user» i `formerly_group displayName` deferits post-MVP — confirmar abans PRE si cal paritat completa.
- **G-6:** Suport Manager ACL (`add_conversation_for_others`, kick/leave com Manager) defer MVP — confirmar abans PRE si ops depèn de Manager.

### 7.1 Referència: `osiris.jwt.expiry`

Paràmetre Osiris (`customizeme.cfg` → `[osiris-config] expiry` → `config/osiris.ini`):


| Valor                    | Comportament                                         |
| ------------------------ | ---------------------------------------------------- |
| `0` (**decisió actual**) | Token JWT sense caducitat; vàlid fins `POST /revoke` |
| `> 0` (segons)           | Caducitat automàtica; `checktoken` retorna 401       |


## 8. Historial de domini


| Data       | Feature       | Canvi                                                                                 |
| ---------- | ------------- | ------------------------------------------------------------------------------------- |
| 2026-06-22 | discovery_map | Sembra inicial observada des de codi + exploració brownfield                          |
| 2026-06-25 | discovery_map | RN-13..15 validades; mapa restricted_user; contracte Hub /info                        |
| 2026-06-25 | discovery_map | RN-1..RN-11 validades/ajustades per negoci; estats Activity corregits; TTL documentat |
| 2026-06-25 | discovery_map | RN-7 i RN-12 confirmades per negoci — RN-1..RN-17 tancades                            |
| 2026-07-02 | migrate_apps_plan | RN-1/2/14/16 confirmades per max-api/max-auth MVP abacus; G-C1 token-bypass IP; RN-16 matisada (permís `flag` + Manager + context); PRE smoke §9 deferit ops |
| 2026-07-03 | migrate_messaging_plan | RN-6/7 confirmades stack Redis (max-realtime + max-workers M1); RN-11 parcial (publish `activity:{tenant}:{hash}` OK, delivery pendent RF-8); RN-2 ampliada gateway cache 60s; glossari Redis bus + gateway; flux xat dual legacy/nou; aïllament tenant Redis; PRE smoke messaging §7.0.1 deferit ops |
| 2026-07-06 | migrate_conversations_rest_plan | RN-18..RN-26 REST converses widget (llista, create 1:1/grup, realDisplayName, historial, missatge, owner rename/delete/transfer, add/kick/leave, tags single/archive, límit 200, sync talkingIn); RN-3/7 matisades; glossari tags + permisos subscripció; estats Conversation; flux gestió REST modal; excepcions MVP (`is_allowed_to_see`, Manager G-6); PRE smoke §7.0.3 deferit ops |
| 2026-07-07 | migrate_workers_plan | RN-8 matisada stack nou max-workers FCM (chat `chat:{tenant}:{convId}:notify` → `notify_chat`; activitat `activity:{tenant}:{hash}` → `notify_activity`; filtres sender/`#pushdebug`, `unsubscribedToPush`); RN-10 matisada syncacl Celery `process_acl` + max-api `context_acl`; RN-7 pipeline worker complet MVP local (persist + inbox STOMP + `publish_chat_notify`); RN-11 parcial actualitzada (push FCM OK, STOMP delivery pendent topology-reconcile); fluxos xat/syncacl/publicar activitat; excepcions tenant listener, maxtweety deferit, PRE smoke §7.0.5 |
| 2026-07-10 | migrate_blobs_gridfs | RN-27..RN-29 GridFS avatars+attachments a `max_{instance}`; ingest `var/avatars`+`var/repository`; escriptura nova directa GridFS; GET avatar públic (RN-28); cadena lectura adjunts (RN-29); glossari GridFS + BLOBS_SOURCE_DIR; pilot local abacus + enginyersbcn |
| 2026-07-10 | migrate_hub_api_admin | RN-30..RN-31 hub-api REST admin `/api/*` (Mongo `hub`, RBAC Manager `admin_users`, auth `X-Oauth-*`+checktoken); RN-9 matisada (`/info` flat des Mongo); RN-10 matisada (entrada `POST .../services/syncacl` hub-api→Redis, sense Rabbit); entitats Hub admin user + deployment/component; flux admin hub; excepcions MVP (styles, syncacl parcial, syncldapgroup 501); §7.0.6 feature 9 tancada |
| 2026-07-29 | migrate_ops_logging | RN-32 correlació `request_id` end-to-end (nginx JSON + serveis Python + Redis/Celery + httpx); RN-33 `log_channel` workers paritat 5 fichers legacy; RN-34 excepcions Hub Mongo amb `request_id`; glossari request_id/log_channel/Hub exception; §7.0.7 smoke PRE logging deferit ops |


