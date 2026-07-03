# Guard (spec) — feature 8 `migrate_conversations_rest_plan`

**Veredicto:** APPROVED

## Resumen

El spec documenta amb fidelitat el model ACL legacy de converses (subscripció `talkingIn` + `_owner`) per kick/leave, delete owner-only, add participant i transfer. La distinció crítica OAuth invocador vs `{username}` del path (leave self vs kick) està explícita a §3.9 i RF-10, alineada amb `get_request_actor_username` legacy (URI sobre escriu OAuth). No hi ha forats HIGH/CRITICAL oberts; resten recomanacions MEDIUM de contracte d'entrades per al implementer.

## Hallazgos

| ID | Severidad | OWASP | Hallazgo | Ubicación en spec | Recomendación |
|----|-----------|-------|----------|-------------------|---------------|
| G-S1 | MEDIUM | A03 | No hi ha contracte explícit de validació d'entrades (`username` path/body com a string literal, rebutjar operadors Mongo `$…`; `conv_id`/`after`/`before` com ObjectId vàlid → 400 si malformat) | RF-2, RF-4, RF-9, RF-10; §5 | Afegir a §5.4 o nota a RF-4: lookups per igualtat exacta; `ObjectId.is_valid` abans de query (patró ja present a `conversation_writes._conversation_id_filter`) |
| G-S2 | MEDIUM | A01 | RF-6 limita PUT a `displayName`, però §3.4 llista camps mutables legacy (`permissions`, `tags`, `participants`). Risc d'implementació amb mass-assignment si s'exposa tot el schema sense whitelist MVP | RF-6 vs §3.4 | Explicitar a RF-6: MVP **rebutja** camps extra amb 400 (whitelist `displayName`); ampliació post-MVP només owner |
| G-S3 | LOW | A01 | Manager bypass ACL (`add_conversation_for_others`, delete com Manager, etc.) deferit a G-6 sense decisió de paritat vs hardening | G-6, §3.2, §3.5 | Documentar decisió: MVP sense bypass Manager (més restrictiu que legacy) o llistar endpoints afectats si PRE ho exigeix |
| G-S4 | LOW | A04 | Sense rate limiting en endpoints d'escriptura (create, kick, add participant) | — | [INFO] Acceptable MVP brownfield; valorar a feature `debt` PRE |
| G-S5 | INFO | A09 | Sense requisit de logging d'esdeveniments de seguretat (kick, delete, transfer) sense PII | — | Opcional: log estructurat `{event, conv_id, oauth_user, target_user}` sense contingut missatge |

## Checklist de diseño

- [x] Modelo de permisos explícito (§3.4, §3.9, RF-7..RF-10)
- [x] Kick vs leave: OAuth invocador + permís `kick`/`unsubscribe`; path `{username}` = objectiu (§3.9)
- [x] Owner grup no pot marxar sense transferir (RF-10 + test legacy mapejat)
- [x] Owner no pot kick en 1:1 (RF-10 + `test_owner_out_user_two_people_conversation`)
- [x] Delete conversa només `_owner` (RF-7; legacy Owner principal)
- [x] Add participant: grup, invite, visibilitat, límit 200 (RF-9)
- [x] Transfer ownership: owner actual + target participant subscrit (RF-8)
- [x] Scope OAuth `widgetcli` (§5.4, RN-1)
- [x] 403/404 per no participant / recurs inexistent (RF-3, RF-4, RF-11)
- [x] Mòdul `conversation_permissions.py` planificat (§5.1)
- [x] Tests ACL legacy portats (~48 casos §7)
- [ ] Validació literal usernames / ObjectId al contracte API ← G-S1
- [ ] Whitelist camps PUT MVP ← G-S2
- [ ] Decisió documentada bypass Manager ← G-S3

## Cobertura vs legacy (`src/max/max/rest/conversations.py`, `models/conversation.py`)

| Vector | Legacy | Spec | Estado |
|--------|--------|------|--------|
| Leave (self) | `unsubscribe` + `is_self_operation` (`security/__init__.py:17-22`) | §3.9, RF-10 | OK |
| Kick | `kick` + `not is_self_operation`; permisos sobre subscripció OAuth (`request.creator`) | §3.9, RF-10; `remove_participant(..., actor_oauth, target_username)` §5.2 | OK |
| Actor path vs OAuth | URI `{username}` sobre escriu OAuth per `actor_username` (`request.py:145-157`) | §3.9 distingeix OAuth = path (leave) vs OAuth ≠ path (kick) | OK |
| Owner leave grup | Owner sense `unsubscribe` → 403 | RF-10, test `test_conversation_owner_cannot_leave_conversation` | OK |
| Delete conversa | `delete_conversation` — Owner/Manager; spec MVP només `_owner` | RF-7 | OK (Manager defer G-6) |
| Modify/rename | `modify_conversation` — Owner | RF-6 | OK |
| Add participant | `invite` + grup + `is_allowed_to_see` | RF-9 | OK |
| Transfer owner | `transfer_ownership` — Owner; body `actor.username` = nou owner | RF-8 | OK |
| POST create participants | Validació buit/duplicats/actor dins/participant visible | RF-2 | OK |
| `_after_subscription_remove` tags | `single`/`archive`/participants | RF-10, §3.9 | OK |

## Cambios requeridos (si aplica)

Cap bloquejant per a `spec_ready`. Recomanacions no bloquejants per l'implementer (poden incorporar-se al spec en una passada menor):

1. **G-S1:** Afegir paràgraf «Validació d'entrades» a §5.4: usernames com a strings escalars (lookup per `username` exacte, lowercase); `conv_id`/`after`/`before` validats com ObjectId abans de consulta Mongo.
2. **G-S2:** Clarificar RF-6: PUT MVP accepta només `displayName`; altres camps → 400.
3. **G-S3:** Tancar G-6 amb decisió explícita Manager bypass (fora MVP vs paritat).

## Dependencias / injection (focus sol·licitat)

| Àrea | Avaluació |
|------|-----------|
| **Kick/leave** | Model sound; implementació ha de separar `oauth_user` (ACL) de `path_username` (objectiu de `removeSubscription`). No confiar en body per al target (widget envia `{}`). |
| **Owner-only delete** | RF-7 + tests `test_conversation_owner_deletes_conversation` / `test_non_conversation_owner_cannot_delete_conversation`. Verificar `_owner == oauth_user`, no només pertinença a `participants`. |
| **Participant validation** | RF-2/RF-9 cobreixen existència usuari, visibilitat, duplicats, límit 200, tag `group`. Cal lookup usuari abans d'escriure (paritat `users[participant]` legacy). |
| **Injection** | Queries per `_id` ObjectId i `username` literal — no documentat explícitament (G-S1). Contingut missatge/note: fora d'injection NoSQL; XSS és responsabilitat widget (render HTML escapado). |
