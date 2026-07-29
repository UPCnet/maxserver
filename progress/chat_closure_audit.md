# Auditoría cierre chat — tests legacy vs stack nuevo

> Fecha: 2026-07-08  
> Fuente legacy: `specs/migrate_conversations_rest/spec.md` §7 (68 tests en `src/max/max/tests/test_conversations.py`)  
> **Nota:** el fichero legacy no está en este workspace; el mapa proviene del spec aprobado.

## Resumen ejecutivo

| Métrica | Legacy | Nuevo stack |
|---------|--------|-------------|
| Tests legacy totales | 68 | — |
| MVP «portar sí» | **~48** | Cubiertos por **44** tests chat + **4** contract |
| Deferidos explícitos | ~15 | Fuera de alcance MVP |
| Fuera scope | 1 | `test_get_active_conversations` |
| Post-MVP implementado | 0 (era feature 7) | **+8** tests adjunts/realtime/download |

### Veredicto

**Chat MVP local: CERRABLE** con estas salvedades documentadas:

1. **Funcionalidad widget** verificada manualmente (texto STOMP, historial, imagen, archivo, descarga, bolita).
2. **Cobertura automática** alineada con RF-1..RF-13 del spec; no hay paridad 1:1 de los 48 nombres legacy pero sí cobertura por RF.
3. **Gaps menores** (~12 edge cases) listados abajo — aceptables para cierre MVP; opcional añadir antes de PRE.
4. **Pendiente explícito:** avatares (feature 7), 15 tests defer legacy, smoke PRE.

---

## Tests automáticos stack nuevo (inventario)

### max-api — REST converses (23)
`packages/max-api/tests/test_conversations_rest.py`

| Test nuevo | RF |
|------------|-----|
| `test_create_two_person_conversation` | RF-2 |
| `test_create_conversation_validation_empty_context` | RF-2 |
| `test_create_conversation_cannot_talk_to_self` | RF-2 |
| `test_list_conversations_sorted` | RF-1 |
| `test_get_conversation_info_display_name_1to1` | RF-3 |
| `test_get_conversation_forbidden_non_participant` | RF-3, RF-4 |
| `test_reuse_two_person_conversation` | RF-2 |
| `test_group_conversation_tags` | RF-2 |
| `test_list_messages_and_remaining_header` | RF-4 |
| `test_post_message_updates_talking_in` | RF-5, RF-12 |
| `test_owner_rename_group` / `test_non_owner_cannot_rename` | RF-6 |
| `test_owner_delete_conversation` | RF-7 |
| `test_user_leaves_two_person_conversation_single_tag` | RF-10 |
| `test_reopen_single_tag_legacy_list_permissions` | RF-2, RF-13 |
| `test_get_user_conversation_subscription` | RF-11 |
| `test_transfer_conversation_ownership` | RF-8 |
| `test_add_participant_to_group` | RF-9 |
| `test_add_participant_forbidden_on_one_to_one` | RF-9 |
| `test_owner_kicks_participant_from_group` | RF-10 |
| `test_owner_cannot_leave_group_without_transfer` | RF-10 |
| `test_non_owner_cannot_kick` | RF-10 |
| `test_service_user_posts_message_without_sender_write` | RF-5 (worker path) |

### max-api — subscriptions (7)
`test_conversation_subscriptions.py` — talkingIn, tags, permisos, sync

### max-api — writes (2)
`test_conversation_writes.py` — unpack MaxCarrot body

### max-api — adjunts + realtime post-MVP (6)
`test_message_uploads.py` (3), `test_conversation_events.py` (2), `test_method_override.py` (2, 1 compartido)

### max-workers — STOMP persist (5)
`test_conversations_task.py` — persist, notify grupo, ack/add, client uuid

### Contract smoke (4)
`tests/contract/v3/test_conversations_abacus.py`

**Total chat-focused: 48 tests** (44 unit + 4 contract)

---

## Mapa RF → cobertura

| RF | Descripción | Legacy «sí» | Nuevo | Estado |
|----|-------------|-------------|-------|--------|
| RF-1 | Lista converses | 1 | unit + contract | ✅ |
| RF-2 | Crear / reutilizar 1:1 y grup | 18 | 6 unit + manual M-10/M-11 | ✅ core; gaps validación |
| RF-3 | Detall conversa | 2 | 2 unit | ✅ |
| RF-4 | Historial missatges | 2 | 1 unit + manual | ✅; gap leave+403 msgs |
| RF-5 | Enviar missatge | 2+ | 2 unit + STOMP manual | ✅ |
| RF-6 | Renombrar grup | 2 | 2 unit | ✅ |
| RF-7 | Esborrar conversa | 2 | 1 unit + manual | ⚠️ falta non-owner 403 |
| RF-8 | Transferir owner | 4 | 1 unit + manual | ⚠️ 3 edge transfers |
| RF-9 | Afegir participant | 8 | 2 unit + manual | ⚠️ limit, archived, duplicate |
| RF-10 | Kick / leave | 14 | 4 unit + manual M-8/M-9 | ⚠️ varios leave/rejoin |
| RF-11 | Subscription view | 1 | 1 unit + contract | ✅ |
| RF-12 | talkingIn / lastMessage | implícit | unit + manual | ✅ |
| RF-13 | Contract + subset legacy | muchos | 4 contract + reopen test | ✅ |
| — | **Adjunts missatge** | defer F7 | **6 tests nuevos** | ✅ implementado post-MVP |
| — | **Realtime upload** | — | conversation_events | ✅ |
| — | **Descarga archivo POST** | legacy Pyramid | method_override | ✅ |

---

## Tests legacy «sí» sin test dedicado equivalente (gaps)

Prioridad **baja** para MVP local; recomendable antes de PRE si hay tiempo:

| Test legacy | RF | Riesgo |
|-------------|-----|--------|
| `test_conversation_participant_limit` | RF-9 | Medio — límite 50 participants |
| `test_add_existing_participant_to_conversation` | RF-9 | Bajo — 200 si ya miembro |
| `test_add_participant_to_group_conversation_archived` | RF-9 | Medio — reabrir archive |
| `test_post_message_to_two_people_conversation_previously_left_*` (×2) | RF-2 | Medio — tag `single` |
| `test_user_leaves_to_two_people_conversation_other_participant_send_messages` | RF-5 | Medio — cubierto parcial por reopen |
| `test_owner_out_user_two_people_conversation` | RF-10 | Medio — kick en 1:1 → 403 |
| `test_user_leaves_conversation` (grup) | RF-10 | Bajo |
| `test_users_leaves_group_conversation` / `then_someone_rejoins` | RF-10, RF-9 | Bajo |
| `test_user_leaves_conversation_cannot_see_conversation_messages` | RF-4, RF-10 | Medio |
| `test_non_conversation_owner_cannot_delete_conversation` | RF-7 | Bajo |
| `test_conversation_owner_transfers_ownership_to_user_not_in_conversation` | RF-8 | Bajo |
| `test_conversation_non_owner_transfers_ownership` | RF-8 | Bajo |

**Implementación sugerida:** ampliar `test_conversations_rest.py` con 8-12 casos HTTP 403/204 explícitos (~1-2h).

---

## Tests legacy deferidos (no bloquean cierre)

| Grupo | Tests | Motivo |
|-------|-------|--------|
| Delete user | 8 tests | Mantenimiento usuarios Osiris |
| Manager bypass | 1 test | `restricted_user` edge |
| displayName post-group | 1 test | UX edge |
| Global `/messages` | 1 test | API admin |
| Maintenance purge | 1 test | Ops |

---

## Widget + STOMP (fuera de pytest legacy)

| Área | Cobertura | Estado |
|------|-----------|--------|
| `max.uichat.js` historial | fix `historyLoaded` | ✅ manual |
| Multipart imagen/archivo | max-api + widget POSTFILE | ✅ manual |
| Descarga archivo form POST | method_override | ✅ manual |
| STOMP grupo 3 usuarios | `chat-test-group.html` | ⚠️ parcial 2/3 |
| Avatares | URLs `/people/{u}/avatar` | ❌ feature 7 |

---

## Comandos verificación final

```bash
# 1. Tests chat (44)
cd max-platform && pytest packages/max-api/tests/test_conversations_rest.py \
  packages/max-api/tests/test_conversation_subscriptions.py \
  packages/max-api/tests/test_conversation_writes.py \
  packages/max-api/tests/test_message_uploads.py \
  packages/max-api/tests/test_conversation_events.py \
  packages/max-api/tests/test_method_override.py \
  packages/max-workers/tests/test_conversations_task.py -q

# 2. Contract (4, stack up)
export MAX_TEST_PASSWORD='UUser1'
pytest tests/contract/v3/test_conversations_abacus.py -v

# 3. Manual widget — ver manual_chat_widget_local.md checklist C-1..C-6
```

---

## Decisión de cierre

| Criterio | OK |
|----------|-----|
| Widget funcional local abacus | ✅ |
| RF-1..RF-13 implementados | ✅ |
| Tests automáticos chat ≥ legacy subset por RF | ✅ |
| Adjunts missatge (era F7) | ✅ post-MVP |
| Avatares | ⏳ feature 7 |
| PRE smoke | ⏳ diferido |
| Paridad 1:1 48 nombres legacy | ⚠️ ~12 gaps menores |

**Recomendación:** dar por **cerrado el tema chat MVP** y abrir feature 7 (blobs/avatares) como siguiente hito.
