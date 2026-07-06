# Product Owner (code) — feature 8

**Veredicto:** APPROVED

## Resumen

La implementació max-api reprodueix les regles de domini de converses acordades a l'spec (owner, transfer, kick/leave, tags `group`/`single`/`archive`, sync `talkingIn[]`) amb paritat observable respecte legacy Pyramid. Les desviacions documentades (Manager bypass, `is_allowed_to_see`) coincideixen amb G-6 i l'informe d'implementació; no contradiuen RN-1..RN-17 ni RN-3. Cal afegir RN específiques de xat a `DOMAIN.md` al Modo D.

## Cobertura RN / RF

| RN o RF | Implementación | Estado |
|---------|----------------|--------|
| RN-1 / RF-13 | `require_oauth` + scope `widgetcli` als routers | OK |
| RN-3 / RF-1, RF-11, RF-12 | `talkingIn[]` embed, llistat intersecció subscripció∩participants, `sync_talking_in_*` | OK |
| RN-7 / RF-5, RF-12 | `post_message_to_conversation`, tag `single` re-subscribe, `lastMessage` | OK |
| RN-14/15 | `create_conversation_message` + `allow_service_user` | OK |
| RF-2 create | dedup 1:1, tag `group` ≥3, permisos owner (invite/kick/unsubscribe), rollback | OK |
| RF-3 | `real_display_name` 1:1 vs grup | OK |
| RF-4 | paginació `limit`/`after`/`before`, header `X-Has-Remaining-Items` | OK |
| RF-6 / RF-7 | `require_owner` rename/delete | OK |
| RF-8 transfer | `transfer_conversation_ownership`: subscripció nou owner, permisos invite/kick/unsubscribe | OK |
| RF-9 add | només `group`, límit 200, treu `archive`, activity subscribe | OK |
| RF-10 leave/kick | `can_remove_participant`: owner grup 403 leave; kick requereix `kick`+grup; 1:1 kick 403; `_after_subscription_remove` tags | OK |
| RF-2/9 visibilitat | `is_allowed_to_see` no replicat | DEFER (documentat) |
| Manager ACL | `is_manager` a `conversation_permissions.py` no cablejat als routers | DEFER G-6 (documentat) |

## Validació owner / kick / leave / grup (codi vs legacy)

| Regla | Legacy (`conversation.py`, `conversations.py`) | max-api | Estado |
|-------|--------------------------------------------------|---------|--------|
| Owner grup no pot marxar | owner sense `unsubscribe` → 403 | `can_remove_participant` L103-104 | OK |
| Transfer owner + permisos | invite/kick nou; unsubscribe antic | `transfer_conversation_ownership` L493-499 | OK |
| Owner no pot kick 1:1 | 403 (`test_owner_out_user_two_people_conversation`) | `can_remove_participant` L111-112 | OK |
| Kick requereix `kick`, path≠OAuth | ACL kick + `remove_subscription(target)` | `remove_participant_from_conversation` L597-607 | OK |
| Leave self requereix `unsubscribe` | ACL unsubscribe + self | `can_remove_participant` L105-107 | OK |
| Tag `single` (2 participants, no group) | `_after_subscription_remove` L190-196 | `after_subscription_remove` L626-629 | OK |
| Tag `archive` (grup 1 participant) | L198-204 | L631-634 | OK |
| Grup nou: owner invite/kick, no unsubscribe | create L348-352 | `create_conversation_with_message` L348-352 | OK |
| POST missatge bloquejat si `archive` | ACL add_message | `can_add_message` L44-45 | OK |
| Kick grup: treu participant de llista | legacy usa `request.actor` (path user) | usa `leaving_username` L623 | OK |

## Hallazgos

| ID | Severidad | Hallazgo | Archivo | Recomendación |
|----|-----------|----------|---------|---------------|
| PO-C1 | INFO | `is_allowed_to_see` absent: create/join accepten qualsevol usuari existent (403 legacy per visibilitat) | `conversation_writes.py` L289-292, `add_participant_to_conversation` | Acceptable MVP documentat; confirmar abans PRE si privacitat cross-user és requisit |
| PO-C2 | INFO | Manager bypass no cablejat (`is_manager=False` sempre als routers) | `routers/conversations.py`, `conversation_permissions.py` | Coherent amb defer G-6; Modo D documentar excepció Manager |
| PO-C3 | INFO | Tests unitaris sense cobrir RF-8 (transfer), RF-9 (add), RF-10 (owner leave grup, kick grup, kick 1:1 403) tot i mapatge §7 «Portar sí» | `tests/test_conversations_rest.py` | Recomanat afegir abans PRE; no bloqueja veredicte PO per lògica correcta al codi |
| PO-C4 | INFO | RF-13 contract smoke `test_conversations_abacus.py` skip si stack down; `./init.sh` maxserver pendent reviewer | impl report | Seguir flux harness pre-close |

## Cambios requeridos (si aplica)

*(Cap — regles de domini owner/kick/leave/grup implementades; desviacions explícites i acceptables MVP.)*
