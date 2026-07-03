# Spec — 8-migrate_conversations_rest: Paritat REST converses (widget xat complet)

- **Feature id:** 8
- **Estado del spec:** spec_ready
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Dependencias:** feature 5 (`migrate_apps` — max-api base OAuth), feature 4 (`migrate_messaging` — transport STOMP M1)

## 1. Contexto y objetivo

El widget `max.ui5.js` (`MaxClient` a `max-platform/config/maxuiactivity.js`) usa **REST v3** per tota la gestió de xats (llista, crear grup/1:1, historial, participants, owner, esborrar/marxar) i **STOMP** només per missatges en temps real (feature 4 M1, RN-7).

Avui **max-api** (`max-platform/packages/max-api`) implementa només:

- `GET /{instance}/conversations/{id}` — detall parcial (sense `getInfo` complet)
- `POST /{instance}/people/{username}/conversations/{id}/messages` — persistència missatge (worker STOMP M1)

Sense la resta, la modal «Información del chat» (afegir participant, transferir propietari, expulsar, marxar, esborrar), la llista d'historial i `GET /conversations` **no funcionen** al stack modern.

**Objectiu:** paritat REST converses amb legacy Pyramid (`src/max/max/rest/conversations.py`, `messages.py`) per considerar el **xat widget complet** (junt amb messaging M1).

## 2. Alcance

**Entra:**

- Inventari endpoints legacy vs max-api (§3)
- Implementació max-api + tests unitaris + contracte v3
- Permisos i tags (`group`, `single`, `archive`) paritat legacy
- Sincronització `users.talkingIn[]` i `lastMessage` embed
- URLs v3 del widget **inalterades** (`ROUTES` MaxClient)
- Smoke manual: modal grup + 1:1 + historial (tenant `abacus`, conversa pilot §10)

**NO entra (explícito):**

- Canvis STOMP/gateway (feature 4 — transport M1 tancat)
- Push FCM / `GET /conversations/{id}/tokens` (feature 6 `push`)
- Reescriptura widget
- Avatars conversa (`/conversations/{id}/avatar`) — post-MVP (feature 7 GridFS)
- Adjunts missatge `image`/`file` i descàrregues (`/messages/{id}/image`, `/file/download`) — feature 7
- `GET /conversations/active`, `DELETE /conversations` (purge admin), maintenance admin
- maxtweety
- Provisioning Rabbit (`add_conversation` notifier) — stack nou usa Redis (feature 4/6); **no** cal replicar `RabbitNotifications.add_conversation` a max-api si workers/gateway ja reconcilien topologia xat

---

## 3. Legacy — inventari endpoints detallat

Fonts: `src/max/max/routes.py`, `src/max/max/rest/conversations.py`, `src/max/max/rest/messages.py`, `src/max/max/models/conversation.py`, `src/max/max/deprecations.py`, widget `MaxClient`.

**Nota widget vs ruta interna legacy:** el widget crida `/people/{username}/conversations/{id}` per POST/DELETE participant. Legacy reescriu internament (tween `POST_DEPRECATIONS` / `DELETE_DEPRECATIONS`) cap a `/conversations/{id}/participants[/{username}]`. **max-api ha d'implementar la URL del widget** (contracte v3 públic); opcionalment acceptar també les rutes `/participants` per paritat docs.

**Constants:** `CONVERSATION_PARTICIPANTS_LIMIT = 200` (`src/max/max/__init__.py`).

### 3.1 `GET /conversations`

| Camp | Valor |
|------|-------|
| **Handler** | `getConversations` |
| **Permís** | `list_conversations` — qualsevol usuari autenticat (`Authenticated` + `Manager` a `resources.py`) |
| **Query** | Cap |
| **Body** | — |
| **200** | Array JSON de converses; cada element = `conversation.getInfo(actor.username)` |
| **Ordenació** | Desc per `lastMessage.published` |
| **Font dades** | Intersecció `users.talkingIn[].id` ∩ `conversations` on `participants.username` inclou actor (filtra 1:1 arxivades fora de subscripció) |
| **Errors** | 401 token invàlid; 403 scope ≠ `widgetcli` (RN-1) |

**Forma resposta (per item):** `objectType=conversation`, `id`, `displayName` (via `realDisplayName`), `participants[]`, `tags[]`, `permissions`, `lastMessage` `{published, content, objectType, actor}`, `messages=0` (deprecated).

### 3.2 `POST /conversations`

| Camp | Valor |
|------|-------|
| **Handler** | `postMessage2Conversation` |
| **Permís** | `add_conversation`; actor ha d'estar a `participants[]` llevat `add_conversation_for_others` (Manager) |
| **Body** | Activity message + `contexts[0]`: `{objectType:'conversation', participants:[usernames], displayName?}` + `object:{objectType:'note', content}` |
| **201** | Message flatten amb `contexts[0]` conversa (displayName resolt, tags) |
| **400** | `ValidationError`: contexts buit, participants buit/duplicats, actor fora de participants, message invàlid (rollback conversa si create falla) |
| **403** | `Forbidden`: participant no visible per actor (`is_allowed_to_see`) |

**Regles negoci:**

- 2 participants, sense tag `group` → cerca conversa existent (`participants.$size:2`, `$all` usernames, tags not `group`); reutilitza i afegeix missatge
- Si conversa existent té tag `single` i participant sense subscripció → `addSubscription` + treu `single`
- \>2 participants → nova conversa amb `tags:['group']`, permisos context `{read,write:'subscribed', subscribe:'restricted', unsubscribe:'subscribed'}`
- ≤2 participants → `tags:[]` (no group)
- Grup nou: owner rep `invite`, `kick`; pierde `unsubscribe` (temporal `permanent=False`)
- Crea `subscribe` activity per cada participant nou
- Rollback: si insert missatge falla → `conversation.delete()`

### 3.3 `GET /conversations/{id}`

| Camp | Valor |
|------|-------|
| **Handler** | `getConversation` |
| **Permís** | `view_conversation` — subscripció amb permís `read`, Owner, Manager |
| **200** | `getInfo(username)` |
| **403** | No participant / sense permís read |
| **404** | Conversa inexistent |

**`realDisplayName`:** si no `group` → `displayName` de l'altre participant; si `group` → `displayName` emmagatzemat.

### 3.4 `PUT /conversations/{id}`

| Camp | Valor |
|------|-------|
| **Handler** | `ModifyConversation` |
| **Permís** | `modify_conversation` — **Owner** (creador `_owner`) o Manager |
| **Body** | `{displayName?: string, ...}` — camps mutables: `displayName`, `permissions`, `tags`, `participants` (schema); widget només envia `displayName` |
| **200** | Conversa flatten; propaga `updateUsersSubscriptions` + `updateContextActivities` |
| **403** | No owner |

### 3.5 `DELETE /conversations/{id}`

| Camp | Valor |
|------|-------|
| **Handler** | `DeleteConversation` |
| **Permís** | `delete_conversation` — Owner o Manager |
| **204** | Esborra conversa, `removeUserSubscriptions`, `removeActivities(logical=False)` |
| **403** | No owner |

### 3.6 `PUT /conversations/{id}/owner`

| Camp | Valor |
|------|-------|
| **Handler** | `transferConversationOwnership` |
| **Permís** | `transfer_ownership` — Owner actual o Manager |
| **Body** | `{"actor":{"username":"<nou_owner>"}}` (widget `transferConversationOwnership`) |
| **200** | Conversa flatten; `_owner` = nou usuari |
| **403** | Nou owner no subscrit / no participant / no permís |
| **Side effects** | Nou owner: `invite`, `kick`, revoca `unsubscribe`; antic owner: revoca invite/kick, concedeix `unsubscribe` |

### 3.7 `GET /people/{username}/conversations/{id}`

| Camp | Valor |
|------|-------|
| **Handler** | `getUserConversationSubscription` |
| **Permís** | `view_conversation_subscription` — self (`is_self_operation`) o Manager |
| **200** | Subscripció embed + `displayName`, `lastMessage`, `permissions` de subscripció, `messages=0` |
| **403/404** | Sense subscripció o usuari inexistent |

**Permisos subscripció típics 1:1:** `['read','write','unsubscribe']`. Grup owner: inclou `invite`, `kick`; sense `unsubscribe`.

### 3.8 `POST /people/{username}/conversations/{id}`

| Camp | Valor |
|------|-------|
| **Handler** | `joinConversation` (via deprecació → `POST /conversations/{id}/participants`) |
| **Permís** | `add_conversation_participant` — subscripció amb `invite` (owner grup) o Manager |
| **Body** | `{}` (widget); legacy injecta `actor` des del path |
| **Actor path** | `username` del path = usuari que s'uneix |
| **201** | Activity `subscribe` flatten — participant nou |
| **200** | Ja subscrit — retorna última activity subscribe |
| **403** | No grup; 2-persones; conversa plena (200); owner sense permís veure usuari; no-owner sense invite |
| **404** | Conversa / usuari inexistent |

**Side effects:** afegeix a `participants`, `addSubscription`, treu tag `archive` si present.

### 3.9 `DELETE /people/{username}/conversations/{id}`

| Camp | Valor |
|------|-------|
| **Handler** | `leaveConversation` (via deprecació → `DELETE /conversations/{id}/participants/{username}`) |
| **Permís** | `delete_conversation_participant` |
| **Leave (self):** | OAuth user = path user + permís `unsubscribe` a subscripció |
| **Kick (owner):** | OAuth user ≠ path user + permís `kick`; **403** si owner intenta kick en 1:1 (test `test_owner_out_user_two_people_conversation`) |
| **204** | `removeSubscription` + `_after_subscription_remove` |
| **403** | Owner grup no pot marxar sense transferir; no-owner kick; no participant |

**`_after_subscription_remove` (tags/participants):**

- Grup ≥2 participants: treu actor de `participants[]`
- 2 participants restants, no group: afegeix tag `single`
- 1 participant restant en grup: afegeix tag `archive`
- Actualitza `talkingIn` dels restants (participants embed)

### 3.10 `GET /conversations/{id}/messages`

| Camp | Valor |
|------|-------|
| **Handler** | `getConversationMessages` |
| **Permís** | `list_messages` — subscripció `read` |
| **Query** | `limit` (default 10), `after`, `before` (ObjectId); mutual exclusion after/before |
| **200** | Array missatges ordre cronològic asc (legacy inverteix DESC `_id`); header `X-Has-Remaining-Items: 1` si n'hi ha més |
| **403** | No participant |

### 3.11 `POST /conversations/{id}/messages`

| Camp | Valor |
|------|-------|
| **Handler** | `add_message` (`messages.py`) |
| **Permís** | `add_message` — subscripció `write` i conversa sense tag `archive` |
| **Body** | Message activity `{object:{objectType:'note', content}, ...}` |
| **201** | Message flatten |
| **Side effects** | Tag `single`: re-subscriu participants absents i treu `single`; notificació Rabbit si mobile (fora scope stack nou) |

**Widget:** `MaxClient.addMessage` → aquest endpoint (alternativa a STOMP).

### 3.12 `POST /people/{username}/conversations/{id}/messages`

| Camp | Valor |
|------|-------|
| **Estat max-api** | ✅ Implementat (`conversation_writes.create_conversation_message`) |
| **Permís** | Actor = sender o `restricted_user` (RN-14, RN-15) |
| **Gap conegut** | No actualitza `talkingIn[].lastMessage` ni re-subscripció `single` — cobert per RF-12 |

### 3.13 Endpoints fora scope

| Método | Ruta | Motiu |
|--------|------|-------|
| GET | `/conversations/active` | Admin/diagnostic |
| DELETE | `/conversations` | Purge Manager |
| GET | `/conversations/{id}/tokens` | Feature 6 push |
| GET/POST | `/conversations/{id}/avatar` | Feature 7 |
| GET | `/messages/{id}/image`, `/file/download` | Feature 7 |

### 3.4 Mapatge permisos subscripció (ACL conversa)

| Permís REST | Condició legacy |
|-------------|-----------------|
| `view_conversation` | `read` a subscripció |
| `list_messages` | `read` |
| `add_message` | `write` + self + no `archive` |
| `delete_conversation_participant` (leave) | `unsubscribe` + self |
| `delete_conversation_participant` (kick) | `kick` + not self |
| `add_conversation_participant` | `invite` |
| `modify_conversation` / `delete_conversation` | `_owner` |
| `transfer_ownership` | `_owner` (Owner) |

---

## 4. Requisitos funcionales

Observables i verificables. Numeració estable per tests i acceptance.

- **RF-1 — Llista de converses** — `GET /{instance}/conversations` retorna array de converses subscrites de l'actor, cadascuna amb `getInfo` (displayName resolt, `lastMessage`, `messages=0`), ordenades desc per `lastMessage.published`. Usuari sense converses → `[]`.

- **RF-2 — Crear conversa i primer missatge** — `POST /{instance}/conversations` accepta body widget (`addMessageAndConversation`); valida participants (no buit, no duplicats, actor dins llista llevat Manager); crea 1:1 reutilitzant parell existent o grup nou amb `tags:['group']` si ≥3 participants; retorna 201 message amb context conversa; errors 400/403 paritat §3.2; rollback si falla insert missatge.

- **RF-3 — Detall conversa** — `GET /{instance}/conversations/{id}` retorna `getInfo` per l'actor: `realDisplayName`, `lastMessage`, `participants`, `tags`, `permissions`, `messages=0`. 403 si no participant; 404 si no existeix.

- **RF-4 — Historial missatges** — `GET /{instance}/conversations/{id}/messages` suporta `limit`, `after`, `before` (ObjectId); retorna missatges ordre asc; `X-Has-Remaining-Items` quan cal; 403 extern.

- **RF-5 — Enviar missatge REST directe** — `POST /{instance}/conversations/{id}/messages` persisteix missatge note com legacy; aplica lògica tag `single` (re-subscriure i treure tag); 403 si `archive` o sense `write`. Complementa STOMP M1 (feature 4).

- **RF-6 — Renombrar grup** — `PUT /{instance}/conversations/{id}` amb `{displayName}` només `_owner`; propaga displayName a `talkingIn[]` dels participants; 403 no-owner.

- **RF-7 — Esborrar conversa** — `DELETE /{instance}/conversations/{id}` només `_owner`; 204; elimina subscripcions i missatges associats (hard delete paritat legacy); 403 no-owner.

- **RF-8 — Transferir propietari** — `PUT /{instance}/conversations/{id}/owner` body `{actor:{username}}`; nou owner ha ser participant subscrit; actualitza permisos subscripció (invite/kick/unsubscribe) paritat §3.6; 403 si no owner o target invàlid.

- **RF-9 — Afegir participant** — `POST /{instance}/people/{username}/conversations/{id}` afegeix usuari a grup; 201 subscribe activity / 200 si ja membre; 403 si 1:1, plena (>200), sense invite, o visibilitat; treu `archive`.

- **RF-10 — Marxar o expulsar** — `DELETE /{instance}/people/{username}/conversations/{id}`: self-leave amb `unsubscribe`; kick per owner amb `kick`; 403 owner grup que intenta marxar, kick sense permís, kick 1:1 per owner; 204; actualitza `participants` i tags (`single`/`archive`) paritat `_after_subscription_remove`.

- **RF-11 — Subscripció usuari** — `GET /{instance}/people/{username}/conversations/{id}` retorna vista subscripció (permisos embed, lastMessage, displayName resolt); self o Manager.

- **RF-12 — Coherència `talkingIn` i `lastMessage`** — Tota operació d'escriptura (POST conversa, POST missatge ambdós paths, leave/kick, add participant, PUT displayName, delete) actualitza `users.talkingIn[]` embed (`participants`, `lastMessage`, `displayName`, `tags`, `permissions`) per afectats. **`create_conversation_message` existent s'estén** per complir aquest RF.

- **RF-13 — Contracte v3 i tests legacy** — Subset de `src/max/max/tests/test_conversations.py` portat a `max-api` (unit) + `max-platform/tests/contract/v3/test_conversations_abacus.py` (smoke tenant abacus). `./init.sh` verd (ratchet maxserver).

---

## 5. Diseño propuesto (max-api)

- **Paquete harness:** `max` → codi a `max-platform/packages/max-api/` (repo GitLab separat; contract tests a `max-platform/tests/contract/v3/`).
- **Sense canvis max-realtime** per gestió REST; STOMP M1 ja cobreix temps real post-POST missatge worker.

### 5.1 Fitxers nous / modificats

| Fitxer | Responsabilitat |
|--------|-----------------|
| `src/max_api/routers/conversations.py` | Ampliar: GET list, POST create, GET messages, POST message, PUT, DELETE, PUT owner, GET/POST/DELETE people/conversation |
| `src/max_api/conversation_writes.py` | Ampliar: create conversation, list, getInfo, messages query, modify, delete, transfer, join, leave, sync talkingIn |
| `src/max_api/conversation_subscriptions.py` | **Nou:** `add_subscription`, `remove_subscription`, `get_subscription`, `grant/revoke_permission`, `prepare_subscription_embed` |
| `src/max_api/conversation_permissions.py` | **Nou:** comprovacions owner/invite/kick/unsubscribe/read/write (paritat ACL legacy) |
| `src/max_api/conversation_queries.py` | **Nou:** `find_two_person_conversation`, `list_user_conversations`, paginació missatges |
| `tests/test_conversations_rest.py` | **Nou:** paritat casos legacy (subset §7) |
| `tests/test_conversation_subscriptions.py` | **Nou:** talkingIn, tags, permisos |
| `max-platform/tests/contract/v3/test_conversations_abacus.py` | **Nou:** smoke contracte CI |

### 5.2 Funcions clau (`conversation_writes.py` / nous mòduls)

```text
# Lectura
list_conversations_for_user(db, username) -> list[dict]
serialize_conversation_info(conversation, viewer_username) -> dict
list_conversation_messages(db, conv_id, *, limit, after, before) -> tuple[list, remaining]

# Escriptura
create_conversation_with_message(db, actor, payload) -> dict  # RF-2
post_message_to_conversation(db, conv_id, actor, payload) -> dict  # RF-5; unifica amb create_conversation_message
update_conversation_display_name(db, conv_id, owner, display_name) -> dict
delete_conversation(db, conv_id, owner) -> None
transfer_conversation_ownership(db, conv_id, owner, new_owner_username) -> dict
add_participant_to_conversation(db, conv_id, inviter, new_username) -> tuple[dict, int]
remove_participant_from_conversation(db, conv_id, actor_oauth, target_username) -> None

# Subscripcions (conversation_subscriptions.py)
sync_talking_in_last_message(db, conv_id, message_doc | None) -> None
after_subscription_remove(db, conversation, leaving_username) -> None
after_subscription_add(db, conversation, username) -> None  # noop Redis si feature 4 OK
```

### 5.3 Models Mongo (col·leccions existents — sense migració schema)

**`conversations`:**

| Camp | Tipus | Notes |
|------|-------|-------|
| `_id` | ObjectId | `id` a API |
| `objectType` | `"conversation"` | |
| `participants` | `[{username, displayName, objectType:'person'}]` | |
| `tags` | `string[]` | `group`, `single`, `archive` |
| `displayName` | string | Grups; 1:1 calculat per viewer |
| `permissions` | object | Defaults create §3.2 |
| `_owner`, `_creator` | username | Owner = creador inicial; canvia amb transfer |
| `published` | datetime | |

**`messages`:** documents `objectType:'message'`, `verb:'post'`, `contexts[].id` = conv_id (índex query historial).

**`users.talkingIn[]` (embed):**

| Camp embed | Notes |
|------------|-------|
| `id` | conv_id string |
| `objectType` | `conversation` |
| `participants`, `tags`, `displayName` | Còpia sincronitzada |
| `permissions`, `_grants`, `_vetos` | ACL subscripció |
| `lastMessage` | `{published, content, objectType, actor}` |

**`activity`:** verb `subscribe` en afegir participant (RF-9); reutilitzar patró insert legacy.

### 5.4 Constants i config

- `CONVERSATION_PARTICIPANTS_LIMIT = 200` — mateix valor legacy.
- OAuth: `require_oauth`, scope `widgetcli` (RN-1).
- Service user: `get_restricted_user(instance)` per POST missatge worker (RN-14/15).

---

## 6. Criterios de aceptación y plan de tests

### 6.1 Criterios de aceptación

- [ ] **RF-1..RF-12** implementats a max-api amb tests unitaris verds
- [ ] **RF-13** contract test converses a CI (`test_conversations_abacus.py`)
- [ ] Widget modal «Información del chat» operativa local abacus: grup pilot `6555ec4e1453f973b02e28af` («Grup Alberto») — owner rename, add, kick, transfer, leave (no owner), delete
- [ ] Crear grup nou des del widget + historial scroll + missatge STOMP M1
- [ ] Crear/reobrir 1:1 amb tags `single` / rejoin verificat
- [ ] `./init.sh` verd (ratchet maxserver)

### 6.2 Plan de tests

| RF | Unit (`max-api/tests/`) | Contract (`max-platform/tests/contract/v3/`) | Manual widget |
|----|-------------------------|-----------------------------------------------|---------------|
| RF-1 | `test_list_conversations_sorted` | GET `/conversations` auth abacus | Llista xats widget |
| RF-2 | create 1:1, group, dedup, validacions 400 | POST `/conversations` | Nou xat grup / 1:1 |
| RF-3 | getInfo displayName 1:1 vs group | GET `/conversations/{id}` | Detall modal |
| RF-4 | paginació after/before, remaining header | GET messages amb limit | Scroll historial |
| RF-5 | post message, single rejoin | POST `/conversations/{id}/messages` | Enviar missatge REST |
| RF-6 | owner rename / 403 | — | Renombrar grup modal |
| RF-7 | owner delete / 403 | — | Esborrar xat |
| RF-8 | transfer + leave antic owner | PUT owner | Transferir corona modal |
| RF-9 | add / 403 1:1 / 200 duplicate | POST people/conversation | Afegir participant |
| RF-10 | leave, kick, archive, single, owner 403 | DELETE people/conversation | Kick / marxar modal |
| RF-11 | subscription permissions | GET people/conversation | — |
| RF-12 | talkingIn lastMessage després POST/leave | GET `/people/{u}` post-operació | Refresh llista xats |
| RF-13 | — | `test_conversations_abacus.py` full smoke | `chat-test-group.html` |

**Fixtures:** Mongo test DB (pytest `conftest` existent max-api); mock OAuth actor; dades inspirades en `src/max/max/tests/mockers.py` (`message`, `group_message`, `message2`).

**Manual:** `max-platform/config/chat-test-group.html`, script `max-platform/scripts/smoke-group-chat.py` (ampliar per REST modal).

---

## 7. Mapatge tests legacy → RF

Font: `src/max/max/tests/test_conversations.py` (68 tests). **MVP implementació:** columna «Portar» = sí/no.

| Test legacy | RF | Portar MVP |
|-------------|-----|------------|
| `test_post_message_to_conversation_does_not_exists_yet` | RF-2 | sí |
| `test_post_message_to_conversation_to_oneself` | RF-2 | sí |
| `test_post_message_to_conversation_to_only_oneself` | RF-2 | sí |
| `test_post_message_to_conversation_without_context` | RF-2 | sí |
| `test_post_message_to_conversation_without_participants` | RF-2 | sí |
| `test_post_message_to_conversation_without_sender_in_participants` | RF-2 | sí |
| `test_post_message_to_conversation_does_not_exists_yet_with_wrong_message_type` | RF-2 | sí |
| `test_post_message_to_conversation_check_conversation` | RF-2, RF-3 | sí |
| `test_get_user_conversation_subscription` | RF-11 | sí |
| `test_last_message_in_user_info` | RF-12 | sí |
| `test_post_messages_to_an_already_existing_two_people_conversation_check_not_duplicated_conversation` | RF-2 | sí |
| `test_post_message_to_new_conversation_check_message_not_in_another_conversation` | RF-2 | sí |
| `test_post_messages_to_an_already_existing_conversation` | RF-2 | sí |
| `test_post_messages_to_a_known_conversation_without_specifying_participants` | RF-2 | sí |
| `test_get_messages_from_a_conversation_as_a_recipient` | RF-4 | sí |
| `test_get_conversation_for_user_not_in_participants` | RF-3 | sí |
| `test_get_messages_from_a_conversation_for_user_not_in_participants` | RF-4 | sí |
| `test_get_conversations_for_an_user` | RF-1 | sí |
| `test_post_message_to_inexistent_group_conversation_creates_conversation` | RF-2 | sí |
| `test_post_message_to_inexistent_group_conversation_with_oneself_repeated` | RF-2 | sí |
| `test_post_messages_to_existing_group_conversation_creates_another_conversation` | RF-2 | sí |
| `test_post_message_to_group_conversation_check_participants_reception` | RF-2, RF-12 | sí |
| `test_add_inexistent_participant_to_inexistent_conversation` | RF-9 | sí |
| `test_add_participant_to_inexistent_conversation` | RF-9 | sí |
| `test_add_participant_to_conversation` | RF-9, RF-12 | sí |
| `test_add_participant_to_two_people_conversation` | RF-9 | sí |
| `test_non_owner_add_participant_to_conversation` | RF-9 | sí |
| `test_conversation_participant_limit` | RF-9 | sí |
| `test_add_existing_participant_to_conversation` | RF-9 | sí |
| `test_user_leaves_two_people_conversation` | RF-10, RF-13 | sí |
| `test_post_message_to_two_people_conversation_previously_left_one_rejoins` | RF-2, RF-13 | sí |
| `test_post_message_to_two_people_conversation_previously_left_another_rejoins` | RF-2, RF-13 | sí |
| `test_user_leaves_to_two_people_conversation_other_participant_send_messages` | RF-5, RF-13 | sí |
| `test_user_leaves_to_two_people_conversation_other_participant_send_message_by_username` | RF-5 | sí |
| `test_user_leaves_to_two_people_conversation_test_manager_send_message_by_username` | RF-5 | defer (Manager) |
| `test_owner_out_user_two_people_conversation` | RF-10 | sí |
| `test_delete_user_previously_leave_two_people_conversation` | RF-10 | defer (delete user) |
| `test_delete_user_two_people_conversation` | RF-10 | defer |
| `test_delete_user_unsubscribe_two_people_conversation` | RF-10 | defer |
| `test_delete_user_unsubscribe_group_conversation` | RF-10 | defer |
| `test_after_delete_user_start_two_people_conversation` | RF-2 | defer |
| `test_after_delete_user_add_message_two_people_conversation` | RF-5 | defer |
| `test_after_delete_user_add_message_group_conversation_archived` | RF-9, RF-10 | defer |
| `test_add_participant_to_group_conversation_archived` | RF-9, RF-13 | sí |
| `test_user_deleted_reappear_remove_tag_archive_in_two_people_conversation` | RF-13 | defer |
| `test_user_deleted_reappear_in_two_people_conversation` | RF-13 | defer |
| `test_user_deleted_reappear_before_user_leaves_to_two_people_conversation` | RF-10 | defer |
| `test_user_leaves_conversation` | RF-10 | sí |
| `test_users_leaves_group_conversation` | RF-10, RF-13 | sí |
| `test_users_leaves_group_conversation_then_someone_rejoins` | RF-9, RF-13 | sí |
| `test_conversation_owner_cannot_leave_conversation` | RF-10 | sí |
| `test_conversation_owner_transfers_ownership` | RF-8, RF-10 | sí |
| `test_conversation_owner_transfers_ownership_to_user_not_in_conversation` | RF-8 | sí |
| `test_conversation_owner_transfers_ownership_to_inexistent_user` | RF-8 | sí |
| `test_conversation_non_owner_transfers_ownership` | RF-8 | sí |
| `test_non_conversation_participant_cannot_leave_conversation` | RF-10 | sí |
| `test_user_leaves_conversation_other_participants_keep_seeing_messages` | RF-10 | sí |
| `test_user_leaves_conversation_cannot_see_conversation_messages` | RF-4, RF-10 | sí |
| `test_conversation_owner_kicks_user` | RF-10 | sí |
| `test_non_conversation_owner_kicks_user` | RF-10 | sí |
| `test_conversation_owner_deletes_conversation` | RF-7 | sí |
| `test_conversation_messages_deleted_after_deleting_conversation` | RF-7 | sí |
| `test_conversation_messages_deleted_only` | RF-7 | defer (maintenance) |
| `test_non_conversation_owner_cannot_delete_conversation` | RF-7 | sí |
| `test_conversation_owner_changes_conversation_displayName` | RF-6 | sí |
| `test_non_conversation_owner_cannot_change_conversation_displayName` | RF-6 | sí |
| `test_two_people_conversation_displayName_is_partner_displayName` | RF-3 | sí |
| `test_two_people_conversation_formerly_group_displayName_is_partner_displayName` | RF-3 | defer |
| `test_get_all_messages` | RF-4 | defer (global /messages) |
| `test_get_active_conversations` | — | no (fora scope) |

**Resum port:** ~48 sí MVP · ~15 defer (delete user, Manager edge, maintenance) · 1 no · 4 defer displayName post-group.

---

## 8. Dependències features 4 / 5 / 6

| Feature | Relació | Detall |
|---------|---------|--------|
| **5 migrate_apps** | **Prereq bloquejant** | max-api FastAPI, OAuth `require_oauth` (RN-1/2), tenant `/{instance}/`, Mongo `max_db(instance)`, deploy abacus MVP |
| **4 migrate_messaging M1** | **Paral·lel / complementari** | Transport temps real STOMP OK; worker `persist_message` → `POST .../people/.../messages` (RF-12 estén sync talkingIn). Gateway Redis **no** requereix canvis per REST converses. Smoke grup: `chat-test-group.html`, conversa pilot §10 |
| **6 migrate_workers** | **Post-MVP parcial** | `GET /conversations/{id}/tokens` push FCM; topology-reconcile Redis post-restore; **no** bloqueja RF-1..RF-12 widget modal/historial |
| **7 migrate_blobs_gridfs** | **Post-MVP** | Imatges/fitxers missatge i avatar conversa |

**Ordre implementació recomanat:** 5 (base) → **8 (aquest spec)** en paral·lel amb 4 tancat → 6 (push) → 7 (adjunts).

---

## 9. Riesgos / preguntas abiertas

- [ ] **G-1 — Subset tests legacy:** MVP ~48 tests (§7); tests «delete user» i `formerly_group displayName` deferits — confirmar amb negoci si cal abans PRE.
- [ ] **G-2 — Adjunts missatge:** `message_with_image` / `file` fora scope; widget pot mostrar historial text OK però no adjunts fins feature 7.
- [ ] **G-3 — RabbitNotifications:** legacy crida `notifier.add_conversation` en create; stack nou confia Redis/feature 4 — verificar que nou participant rep STOMP després de RF-9 sense reintroduir Rabbit.
- [ ] **G-4 — POST missatge worker vs talkingIn:** implementació actual `create_conversation_message` incompleta (RF-12); cal unificar amb RF-5 abans smoke widget complet.
- [ ] **G-5 — Rutes `/conversations/{id}/participants`:** implementar només URL widget o també alias deprecació legacy (baixa prioritat).
- [ ] **G-6 — Manager bypass:** tests ACL Manager (`add_conversation_for_others`) — defer MVP llevat que PRE ho requereixi.

---

## 10. Verificación grupo STOMP (feature 4, pre-close)

Conversa pilot Mongo abacus (REST modal + STOMP):

| Camp | Valor |
|------|-------|
| ID | `6555ec4e1453f973b02e28af` |
| displayName | Grup Alberto |
| participants | ulearn.user1, ulearn.user3, ulearn.user4 |

Pàgina prova: `max-platform/config/chat-test-group.html`  
Script smoke: `max-platform/scripts/smoke-group-chat.py` (LDAP UPC o exec dins xarxa Docker).

**Ampliació post-RF-1..RF-12:** smoke ha de validar modal REST (rename, add/kick/transfer/leave/delete) **més** missatge STOMP ja cobert per feature 4.
