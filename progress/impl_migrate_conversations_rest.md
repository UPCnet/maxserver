# Implementació — Feature 8: migrate_conversations_rest_plan

| Camp | Valor |
|------|-------|
| Data | 2026-07-03 |
| Package | `max` → `max-platform/packages/max-api/` |
| Spec | `specs/migrate_conversations_rest/spec.md` |
| Implementador | agent / sessió |
| Proves manuals | [`progress/manual_migrate_conversations_rest.md`](./manual_migrate_conversations_rest.md) |

## Resum executiu

S'ha implementat la paritat REST converses v3 a **max-api** (RF-1..RF-12): llista, crear 1:1/grup, detall, historial, missatges, rename, delete, transfer owner, join/leave/kick, subscripció usuari i sincronització `talkingIn.lastMessage`. Router ampliat amb 12 endpoints nous/modificats. **63 tests** unitaris verds; contracte smoke `test_conversations_abacus.py` afegit (requereix stack + LDAP).

## Cobertura del spec

| RF | Requisit (breu) | On està | Com es verifica |
|----|-----------------|---------|-----------------|
| RF-1 | Llista converses | `conversation_queries.py`, `routers/conversations.py` | `test_list_conversations_sorted` |
| RF-2 | Crear conversa + missatge | `conversation_writes.create_conversation_with_message` | `test_create_two_person_conversation`, `test_reuse_two_person_conversation`, `test_group_conversation_tags` |
| RF-3 | Detall getInfo | `get_conversation_info`, `serialize_conversation_info` | `test_get_conversation_info_display_name_1to1`, `test_get_conversation_forbidden_non_participant` |
| RF-4 | Historial missatges | `list_conversation_messages` | `test_list_messages_and_remaining_header` |
| RF-5 | POST missatge directe | `post_message_to_conversation` | `test_post_message_updates_talking_in` |
| RF-6 | Rename grup | `update_conversation_display_name` | `test_owner_rename_group`, `test_non_owner_cannot_rename` |
| RF-7 | Delete conversa | `delete_conversation` | `test_owner_delete_conversation` |
| RF-8 | Transfer owner | `transfer_conversation_ownership` | `test_transfer_conversation_ownership` |
| RF-9 | Afegir participant | `add_participant_to_conversation` | `test_add_participant_to_group`, `test_add_participant_forbidden_on_one_to_one` |
| RF-10 | Leave/kick | `remove_participant_from_conversation` | `test_user_leaves_two_person_conversation_single_tag`, `test_owner_kicks_participant_from_group`, `test_owner_cannot_leave_group_without_transfer`, `test_non_owner_cannot_kick` |
| RF-11 | Subscripció usuari | `get_user_subscription_view` | `test_get_user_conversation_subscription` |
| RF-12 | talkingIn + lastMessage | `sync_talking_in_*`, `create_conversation_message` | `test_post_message_updates_talking_in`, `test_sync_talking_in_embed` |
| RF-13 | Contracte CI | `max-platform/tests/contract/v3/test_conversations_abacus.py` | smoke skip si stack down |

## Canvis al codi

### Fitxers nous (max-api)

- `src/max_api/conversation_subscriptions.py` — talkingIn, permisos embed, sync RF-12
- `src/max_api/conversation_permissions.py` — ACL read/write/invite/kick/unsubscribe/owner
- `src/max_api/conversation_queries.py` — llistat, getInfo, paginació missatges
- `tests/test_conversations_rest.py` — 15 tests paritat legacy subset
- `tests/test_conversation_subscriptions.py` — 7 tests subscripcions
- `tests/conversation_fixtures.py` — payloads mockers legacy

### Fitxers modificats (max-api)

- `src/max_api/conversation_writes.py` — create/list/modify/delete/transfer/join/leave + RF-12 single tag
- `src/max_api/routers/conversations.py` — 12 endpoints REST v3
- `tests/conftest.py` — mongomock fixtures
- `pyproject.toml` — mongomock dev dep, pythonpath tests

### Contracte (max-platform)

- `tests/contract/v3/test_conversations_abacus.py` — smoke abacus RF-13

## Contracte API

| Mètode | Ruta | Auth | Descripció |
|--------|------|------|------------|
| GET | `/{instance}/conversations` | OAuth widgetcli | RF-1 llista |
| POST | `/{instance}/conversations` | OAuth | RF-2 crear + missatge |
| GET | `/{instance}/conversations/{id}` | OAuth | RF-3 detall |
| PUT | `/{instance}/conversations/{id}` | OAuth owner | RF-6 rename |
| DELETE | `/{instance}/conversations/{id}` | OAuth owner | RF-7 delete |
| PUT | `/{instance}/conversations/{id}/owner` | OAuth owner | RF-8 transfer |
| GET | `/{instance}/conversations/{id}/messages` | OAuth read | RF-4 historial |
| POST | `/{instance}/conversations/{id}/messages` | OAuth write | RF-5 missatge |
| GET | `/{instance}/people/{u}/conversations/{id}` | OAuth self | RF-11 subscripció |
| POST | `/{instance}/people/{u}/conversations/{id}` | OAuth invite | RF-9 join |
| DELETE | `/{instance}/people/{u}/conversations/{id}` | OAuth | RF-10 leave/kick |
| POST | `/{instance}/people/{u}/conversations/{id}/messages` | OAuth/service | RF-12 worker STOMP |

## Verificació automàtica

```bash
cd max-platform/packages/max-api && pytest -q
```

**Resultat:** 63 passed (2026-07-06).

## Desviacions del spec

- **Manager bypass** (`add_conversation_for_others`, kick Manager): defer MVP §7 — no implementat.
- **`is_allowed_to_see`**: no replicat (visibilitat restringida); create/join accepten qualsevol usuari existent.
- **Rabbit `add_conversation`**: omitit (stack nou Redis/feature 4).
- **Rutes alias `/participants`**: només URL widget (§3 nota).

## Notes tècniques

- `create_conversation_message` ara rep `users` collection i aplica tag `single` + sync `talkingIn`.
- Paginació missatges: `limit+1`, header `X-Has-Remaining-Items`, ordre asc cronològic.
- Reviewer + PO/guard code + `./init.sh` abans de `feature-close.sh`.

## Review

- **Veredicte:** APPROVED
- **Data review:** 2026-07-06
- **Informe reviewer:** [`progress/review_008-migrate_conversations_rest_plan.md`](./review_008-migrate_conversations_rest_plan.md)
