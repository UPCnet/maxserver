# Model de domini — maxserver (MAX stack)

> Regles RN-1..RN-26 validades per negoci; RN-1, RN-2, RN-14, RN-16 i G-C1 confirmades per implementació MVP local abacus (feature 5, 2026-07-02); RN-6, RN-7 i RN-13 (cache gateway) confirmades per stack messaging Redis (feature 4 M1, 2026-07-03); RN-11 parcial (publish OK, delivery activity pendent RF-8); **RN-18..RN-26** (REST converses widget) confirmades per max-api MVP abacus (feature 8, 2026-07-06).

- **Spec de projecte:** `[./PROJECT.md](./PROJECT.md)`
- **Última actualització:** 2026-07-06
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
| **Usuari de servei (service account)** | Compte tècnic per operacions del activity stream; configurat per instància com `restricted_user` + `restricted_user_token` a `config/instances.ini` (chandler). Sense ell el sistema deixa de funcionar.                                                                          |
| **STOMP user exchange**                | Per usuari: `{username}.publish` i `{username}.subscribe` — **legacy:** exchanges RabbitMQ provisionats per `./bin/max.rabbit`; **stack nou:** namespaces STOMP autoritzats pel gateway max-realtime (sense provisioning Rabbit)                                                                 |
| **max-realtime gateway**               | WebSocket STOMP shim (`max-platform/packages/max-realtime`); valida OAuth CONNECT (`login={tenant}:{user}`, `passcode=JWT`); nginx `/{instance}/ws` i `/{instance}/stomp`                                                                                                        |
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
- **Camps clau per domini actiu:** `max_server_url`, `plone_server_url`, `plone_catalog_path`, `styles`
- **Dominis obsolets** (excloure migració): `upc-test`, `upc`, `upcnet`, `ithinkupc`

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
- **RN-7 (validada, matisada)** — Missatges xat es persisteixen a MAX via REST POST. **Legacy:** maxbunny plugin `conversations` consumeix cua `messages` (exchange `conversations`). **Stack nou (max-realtime + max-workers, feature 4):** STOMP SEND → Redis `chat:{tenant}:{convId}:in` → worker `persist_message` → `POST /people/{sender}/conversations/{id}/messages` → notify participants via Redis `user:{tenant}:{user}:inbox` → gateway reenvia STOMP MESSAGE a subscripció `{username}.subscribe`. **REST directe widget:** `POST /conversations/{id}/messages` (complement STOMP); bloquejat si tag `archive`; tag `single` re-subscriu absents i treu tag (RN-21). **Confirmat MVP local M1 (feature 4) + REST paritat (feature 8).**
- **RN-8 (validada)** — Notificacions push es desencadenen per routing keys `*.notifications` i es lliuren via Firebase FCM (maxbunny `push`).
- **RN-9 (validada)** — ulearnhub resol domini client via `/info` i proporciona `max_server_url`, `plone_server_url`, `plone_catalog_path` i estils per instància.
- **RN-10 (validada, matisada)** — syncacl sincronitza permisos/subscripcions MAX. S'envia des d'ulearnhub **i també des de Plone** quan es modifiquen permisos d'usuaris a comunitats.
- **RN-11 (validada, matisada, parcial stack nou)** — Timeline es carrega via REST. **També** es notifica en temps real noves entrades al activity stream de comunitat via WebSocket/STOMP. **Legacy:** MAX publica a exchange `activity` (`notify_context_activity`); binds per context via `./bin/max.rabbit` / `users.subscribedTo[]`; clients subscrits a `{username}.subscribe` reben l'actualització. **Stack nou (feature 4, parcial M1):** `POST /activities` publica a Redis `activity:{tenant}:{context_hash}` (max-api `publish_activity_event`); **delivery** als subscriptors del context **pendent** RF-8/`topology-reconcile` — el gateway **no** obre feed `activity:{tenant}:*` (sense filtrat per `subscribedTo[]`; requisit seguretat G-C1). STOMP s'usa per xat; activity realtime complet → feature 6 + RF-8.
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

## 5. Fluxos de domini

### Publicar activitat (widget)

1. Usuari obté JWT via Osiris (`POST /token`, scope `widgetcli`)
2. Widget crida MAX `POST /activities` amb headers OAuth
3. MAX persisteix a Mongo `activity` + publica event temps real (legacy: exchange `activity`; stack nou: Redis `activity:{tenant}:{hash}` — delivery subscriptors pendent RF-8) + push si cal
4. Timeline es llegeix via REST; subscriptors reben actualització via WebSocket/STOMP quan topologia activity està reconciliada

### Xat en temps real

1. Client connecta via STOMP-over-WebSocket: legacy Rabbit `:15674` o **stack nou** max-realtime (`/{instance}/ws` dev, `/{instance}/stomp` prod) amb `login={tenant}:{user}` + `passcode=JWT`
2. Gateway valida token (checktoken, cache 60s) i autoritza namespace `{username}.publish`
3. Client publica missatge STOMP SEND → `{convId}.messages`
4. **Legacy:** cua `messages` → maxbunny `conversations` → REST POST. **Stack nou:** Redis `chat:{tenant}:{convId}:in` → max-workers `persist_message` → REST POST
5. Notify participants: legacy exchange `{convId}.notifications` → `{username}.subscribe`; stack nou Redis `user:{tenant}:{user}:inbox` → gateway STOMP MESSAGE
6. Push FCM si cal (legacy maxbunny `push`; stack nou pendent feature 6)

### Gestió converses REST (widget modal)

1. Widget obté JWT OAuth (`widgetcli`, RN-1) i crida `GET /conversations` → llista subscrita (RN-18)
2. Crear 1:1/grup: `POST /conversations` amb participants + missatge (RN-19); dedup parell o tag `group`
3. Modal «Información del chat»: detall `GET /conversations/{id}` (RN-20), historial `GET .../messages` (RN-21), rename/delete/transfer owner (RN-22, RN-23)
4. Participants: owner afegeix `POST /people/{u}/conversations/{id}` (RN-24); leave/kick `DELETE` mateixa ruta (RN-25); tags `single`/`archive` segons participants restants
5. Missatge REST alternatiu a STOMP: `POST /conversations/{id}/messages` (RN-21); worker STOMP usa `POST /people/{sender}/conversations/{id}/messages` (RN-7, RN-26)
6. Totes les operacions d'escriptura sincronitzen `users.talkingIn[]` (RN-3, RN-26)

### Sync ACL Plone → MAX

1. Plone o ulearnhub envia syncacl en modificar permisos d'usuaris a comunitats
2. Publica tasca a exchange `syncacl`
3. Worker `syncacl` executa canvis permisos/subscripcions via MAX REST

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
- Activity realtime stack nou: gateway **no** fa `psubscribe activity:{tenant}:*` fins RF-8 — clients no reben events activity per STOMP en M1 (només publish API-side)
- `/token-bypass` Osiris — **G-C1:** només IPs autoritzades (nginx + `TOKEN_BYPASS_ALLOWED_IPS` max-auth); validat MVP local abacus; ajustar IPs reals a PRE/PRO (veure checklist §2)
- Instància multi-tenant: URLs nginx per path `/{instance}/…`
- Dades embed Mongo: migració requereix dump complet per document, no export SQL
- Push vs OAuth tokens: col·leccions diferents — no barrejar en migració
- Hub `/info`: dominis `upc-test`, `upc`, `upcnet`, `ithinkupc` obsolets — no migrar
- Sense límit de mida d'activitat ni fitxers adjunts actualment
- **REST converses MVP (feature 8):** `is_allowed_to_see` (visibilitat restringida entre usuaris en create/join) **no replicat** — create/join accepten qualsevol usuari existent; confirmar abans PRE si privacitat cross-user és requisit
- **REST converses MVP:** bypass **Manager** (`add_conversation_for_others`, kick/leave com Manager) **deferit** (G-6) — només paritat usuari normal
- Conversa tag `archive`: no accepta missatges nous (RN-21); reactivació via add participant (treu `archive`, RN-24) o tag `single` + rejoin (RN-19, RN-21)
- Contract smoke RF-13 i manual curl/widget M-0..M-14: deferits ops PRE (patró feature 5); lògica domini validada per tests unitaris max-api

## 7. Preguntes obertes

*(Cap — RN-1..RN-26 validades; excepcions MVP documentades §6.)*

### 7.0 Smoke PRE (feature 5 — deferit ops)

Execució del smoke OAuth + API + widget embed en entorn **PRE** pendent d'ops (decisió humana 2026-06-29; patró feature 3). Checklist: [`docs/migrate-apps-dryrun-checklist.md` §3](../docs/migrate-apps-dryrun-checklist.md). MVP local abacus tancat sense bloquejar el domini.

### 7.0.1 Smoke PRE messaging (feature 4 — deferit ops)

Execució smoke STOMP/WebSocket + Redis + paritat xat/activity en entorn **PRE** pendent d'ops (decisió humana 2026-07-03; patró feature 5). Checklist: [`docs/migrate-messaging-dryrun-checklist.md` §10](../docs/migrate-messaging-dryrun-checklist.md) (pendent crear). RF-5 delivery activity, RF-8 `topology-reconcile` i contract tests E2E messaging **fora abast M1** — feature 6.

### 7.0.2 Activity delivery stack nou (RF-8 — pendent)

Filtrat delivery activity per `users.subscribedTo[]` (paritat `./bin/max.rabbit`) requereix job `topology-reconcile` post-restore Mongo abans d'obrir feed STOMP activity al gateway. Fins llavors: publish API OK, delivery desactivada (G-C1).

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


