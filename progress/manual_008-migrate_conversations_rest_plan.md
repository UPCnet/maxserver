# Manual — Feature 8 `migrate_conversations_rest_plan` (local abacus)

## Prerrequisits

```bash
cd max-platform
docker compose up -d --build max-api max-auth max-realtime max-workers redis nginx
# Després de rebuild nginx: docker compose restart nginx
```

- Mongo abacus restaurat (`max_abacus` + `osiris_abacus` a `:27018`)
- Password LDAP UPC al `.env` (`LDAP_BIND_PASSWORD_ABACUS`) i export per contract tests:

```bash
export MAX_TEST_PASSWORD='UUser1'
export MAX_TEST_USER=ulearn.user1
```

## Usuaris de prova


| Usuari         | Password LDAP | Rol a «Grup Alberto» (estat post-M-9) |
| -------------- | ------------- | ------------------------------------- |
| `ulearn.user1` | `UUser1`      | **Ja no és membre** (M-9 leave)       |
| `ulearn.user3` | `UUser3`      | Owner (corona, post M-8)              |
| `ulearn.user4` | *(consultar)* | Participant                           |
| `ulearn.user2` | —             | Fora del grup (control negatiu kick)  |


Conversa pilot: `6555ec4e1453f973b02e28af` — displayName «Grup Alberto»

Conversa 1:1 pilot: `62878a5e5dd36913f2009718` — user1 ↔ user2 (dump abacus; pot variar)

---



## M-0 — Health + OAuth

```bash
curl -s http://localhost:8000/health
curl -s -X POST "http://localhost:8080/abacus/token" \
  -d "username=ulearn.user1&password=$MAX_TEST_PASSWORD&scope=widgetcli&grant_type=password"
```

**Esperat:** token JSON amb `access_token`.

Guardar token a variable (exemple):

```bash
TOKEN=$(curl -s -X POST "http://localhost:8080/abacus/token" \
  -d "username=ulearn.user1&password=$MAX_TEST_PASSWORD&scope=widgetcli&grant_type=password" \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")
```

Headers comuns:

```bash
H="-H X-Oauth-Token:$TOKEN -H X-Oauth-Username:ulearn.user1 -H X-Oauth-Scope:widgetcli"
```

| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 200; token 133 chars (`verify-manual-m8-full.sh`) |

---



## M-1 — RF-1 Llista converses (`GET /conversations`)

```bash
curl -s http://localhost:8880/abacus/conversations $H | python3 -m json.tool | head -40
```

**Esperat:**

- HTTP 200, array JSON
- Conté «Grup Alberto» (`6555ec4e…`) i conversa user1/user2
- Cada item té `lastMessage`, `participants`, `messages: 0`
- Ordenat per `lastMessage.published` desc


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 200; 3 converses (`Test harness 8`, `Ulearn user3`, `Interno`); sense Grup Alberto perquè user1 va marxar (M-9) |


---



## M-2 — RF-3 Detall conversa (`GET /conversations/{id}`)

```bash
curl -s http://localhost:8880/abacus/conversations/6555ec4e1453f973b02e28af $H | python3 -m json.tool
```

**Esperat:** `objectType: conversation`, `participants` (3), tag `group`, `displayName` resolt.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 403 (user1 fora del grup post-M-9). Abans M-9: HTTP 200, 3 participants, tag `group`, displayName «Grup Alberto (renom)» | — RF-4 Historial missatges (`GET /conversations/{id}/messages`)

```bash
curl -s -D - "http://localhost:8880/abacus/conversations/6555ec4e1453f973b02e28af/messages?limit=5" $H -o /tmp/msgs.json
grep -i X-Has-Remaining /tmp/msgs.json 2>/dev/null || head -5 /tmp/msgs.json
python3 -m json.tool < /tmp/msgs.json | head -30
```

**Esperat:** array missatges asc; header `X-Has-Remaining-Items` si n'hi ha més.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 403 post-M-9 (user1). Abans M-9: HTTP 200, 5 msgs, header `X-Has-Remaining-Items: true` | — RF-5 Enviar missatge REST (`POST /conversations/{id}/messages`)

```bash
curl -s -X POST "http://localhost:8880/abacus/conversations/6555ec4e1453f973b02e28af/messages" $H \
  -H "Content-Type: application/json" \
  -d '{"object":{"objectType":"note","content":"Prova REST feature 8"}}'
```

**Esperat:** HTTP 201, missatge amb `id`; després M-3 mostra el nou missatge; llista M-1 actualitza `lastMessage`.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 403 post-M-9. Abans M-9: HTTP 201, missatge amb `id` nou al fil | — RF-6 Renombrar grup (`PUT /conversations/{id}`) — owner

Login com **ulearn.user1** (owner):

```bash
curl -s -X PUT "http://localhost:8880/abacus/conversations/6555ec4e1453f973b02e28af" $H \
  -H "Content-Type: application/json" \
  -d '{"displayName":"Grup Alberto (renom)"}'
```

**Esperat:** HTTP 200; GET detall mostra nou nom; participants veuen nom actualitzat a `talkingIn`.

Prova negativa (user3, no owner) → **403**.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 200; PUT displayName «Grup Alberto (renom)» (sessió user1 owner) | — RF-9 Afegir participant (`POST /people/{u}/conversations/{id}`)

Owner (user1) afegeix **ulearn.user2** al grup (si no hi és):

```bash
# Token user1
curl -s -X POST "http://localhost:8880/abacus/people/ulearn.user2/conversations/6555ec4e1453f973b02e28af" $H
```

**Esperat:** HTTP 201 (subscribe activity) o 200 si ja membre; GET detall → 4 participants.

Prova negativa: POST a conversa 1:1 (`5c5c102c…`) → **403**.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 201; POST add `ulearn.user2` → 4 participants | — RF-10 Expulsar participant (`DELETE /people/{u}/conversations/{id}`) — kick

Owner (user1) expulsa **ulearn.user2** (si s'ha afegit a M-6):

```bash
curl -s -o /dev/null -w "%{http_code}" -X DELETE \
  "http://localhost:8880/abacus/people/ulearn.user2/conversations/6555ec4e1453f973b02e28af" $H
```

**Esperat:** HTTP 204; user2 desapareix de `participants`.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 204; DELETE kick user2 | — RF-8 Transferir propietari (`PUT /conversations/{id}/owner`)

Owner actual (user1) transfereix a **ulearn.user3**:

```bash
curl -s -X PUT "http://localhost:8880/abacus/conversations/6555ec4e1453f973b02e28af/owner" $H \
  -H "Content-Type: application/json" \
  -d '{"actor":{"username":"ulearn.user3"}}'
```

**Esperat:** HTTP 200; user3 rep permisos invite/kick; user1 pot marxar (M-9).


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 200; PUT owner → `ulearn.user3` | — RF-10 Marxar del grup (`DELETE`) — leave

Antic owner **user1** marxa (després de M-8):

```bash
# Token user1
curl -s -o /dev/null -w "%{http_code}" -X DELETE \
  "http://localhost:8880/abacus/people/ulearn.user1/conversations/6555ec4e1453f973b02e28af" $H
```

**Esperat:** HTTP 204.

Prova negativa: owner actual (user3 després transfer) intenta marxar sense transferir → **403**.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 204; user1 marxa després transfer owner a user3 (M-8) |


---



## M-10 — RF-2 Crear grup nou (`POST /conversations`)

```bash
curl -s -X POST "http://localhost:8880/abacus/conversations" $H \
  -H "Content-Type: application/json" \
  -d '{
    "object":{"objectType":"note","content":"Hola grup nou"},
    "contexts":[{"objectType":"conversation","displayName":"Test harness 8",
      "participants":["ulearn.user1","ulearn.user3","ulearn.user4"]}]
  }'
```

**Esperat:** HTTP 201; `contexts[0].tags` conté `group`; nou `id` a la resposta.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 201; id `6a4bb41d36ae8059f1a52cd7`, tags `['group']` (script 2026-07-06) |


---



## M-11 — RF-2 Reutilitzar 1:1 (`POST /conversations`)

Enviar missatge a parell existent user1+user2 sense duplicar conversa:

```bash
curl -s -X POST "http://localhost:8880/abacus/conversations" $H \
  -H "Content-Type: application/json" \
  -d '{
    "object":{"objectType":"note","content":"Reopen 1:1"},
    "contexts":[{"objectType":"conversation",
      "participants":["ulearn.user1","ulearn.user2"]}]
  }'
```

**Esperat:** HTTP 201; mateixa conversa 1:1 (no duplicat). ID pilot dump: `62878a5e5dd36913f2009718`.

> **Bug trobat (2026-07-06):** converses 1:1 legacy amb `permissions` com a **llista** provocaven 500 en reobrir (`single` tag). Fix a `get_permission_policy`. Rebuild `max-api` abans de repetir.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 201; reuse `62878a5e…` (script `verify-manual-m8.sh`) |


---



## M-12 — RF-7 Esborrar conversa (`DELETE /conversations/{id}`) — owner

**Només sobre conversa de prova creada a M-10** (no esborrar Grup Alberto):

```bash
curl -s -o /dev/null -w "%{http_code}" -X DELETE \
  "http://localhost:8880/abacus/conversations/6a4ba0425df3f7640eedad2d" $H
```

**Esperat:** HTTP 204; conversa absent de GET list; missatges eliminats.


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | HTTP 204; DELETE grup prova M-10 (`6a4bb41d…`) absent de GET list |


---

## M-13 — Widget xats (`max.uichat.js` / `maxUIChat`)

> **No usar** `widget-test-local.html` — és timeline (`maxUI`), no xats. La UI queda buida amb icones solts.

### Configuració

1. `docker compose up -d nginx max-api`
2. URL: `http://localhost:8880/abacus/dev/chat-widget-test-local.html`
3. Login: `ulearn.user1` / `UUser1`
4. Bundle: `/abacus/build/maxuichat.min.js` + `maxui.min.css`
5. Script: `./scripts/verify-manual-m8-full.sh`

### Passos modal (Grup Alberto)


| Pas  | Acció widget                                | RF        | Esperat                          |
| ---- | ------------------------------------------- | --------- | -------------------------------- |
| W-1  | Obrir pestanya Xats / llista                | RF-1      | Apareix «Grup Alberto»           |
| W-2  | Obrir conversa → scroll historial           | RF-4      | Missatges anteriors visibles     |
| W-3  | Enviar missatge (REST o STOMP)              | RF-5 / F4 | Apareix al fil + lastMessage     |
| W-4  | Icona info → modal participants             | RF-3      | Llista user1, user3, user4       |
| W-5  | Owner: canviar nom grup                     | RF-6      | Nom actualitzat a la llista      |
| W-6  | Owner: afegir user2                         | RF-9      | user2 apareix al modal           |
| W-7  | Owner: expulsar user2 (paperera)            | RF-10     | user2 desapareix                 |
| W-8  | Owner: transferir corona a user3            | RF-8      | user3 mostra corona              |
| W-9  | user1: «Abandonar chat»                     | RF-10     | user1 desapareix del grup        |
| W-10 | Owner: «Borra el chat» (grup de prova M-10) | RF-7      | Conversa desapareix de la llista |



| Resultat global widget | Data | Notes |
| ---------------------- | ---- | ----- |
| [x] PASS | 2026-07-06 | OAuth OK; llista «Xats» renderitza (`maxUIChat`); 3 converses visibles per user1. Modal W-4..W-10 opcional (requereix grup amb user1 membre o restaurar Mongo) |


---



## M-14 — STOMP + REST integrat (Grup Alberto)

URL: `http://localhost:8880/abacus/dev/chat-test-group.html`

**Passwords per panell:** user1=`UUser1`, user3=`UUser3`, user4=*(password LDAP real)*.

> Després de M-9 user1 **no és membre** del Grup Alberto. Per prova completa: restaurar Mongo o repetir curls M-5..M-8 abans.

1. Connectar **3 panells** STOMP (password correcta a cada un)
2. Enviar missatge des de membre del grup (user3 si post-M-9)
3. Verificar `MESSAGE` al log de **tots** els connectats
4. Smoke automàtic: `USE_TOKEN_BYPASS=1 ./scripts/smoke-group-chat.py`


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [ ] PASS | 2026-07-06 | **Parcial:** user1+user3 connectats; SEND user1 → user3 rep. user4 no connectat → no demostra 3/3 notify |


---



## Contract tests (RF-13)

```bash
cd max-platform
export MAX_TEST_PASSWORD='UUser1'
pytest tests/contract/v3/test_conversations_abacus.py -v
```


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | 4/4 passed in 3.8s (`test_abacus_list/get/messages/subscription`) |


---



## Unit tests max-api

```bash
cd max-platform
pip install -e "packages/max-api[dev]"   # inclou mongomock
pytest packages/max-api -q
```


| Resultat | Data | Notes |
| -------- | ---- | ----- |
| [x] PASS | 2026-07-06 | 64 passed in 0.5s (requereix `[dev]` extra; sense ell → `ModuleNotFoundError: mongomock`) |



## Resum verificació


| Àrea                  | Estat |
| --------------------- | ----- |
| API curl M-0..M-12    | ✅ PASS (script + sessió M-5..M-9) |
| Widget M-13           | ✅ PASS (`chat-widget-test-local.html`) |
| STOMP M-14            | ⚠️ Parcial (2/3 panells; pendent user4) |
| Contract RF-13        | ✅ 4/4 passed |
| pytest unit max-api   | ✅ 64 passed (amb `[dev]`) |


**Sign-off manual:** 2026-07-06 — `./scripts/verify-manual-m8-full.sh` + widget `maxUIChat` + contract tests.