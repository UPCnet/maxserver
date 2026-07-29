# Manual — Chat widget local (stack estable + fixes post-MVP)

> Complementa [manual_008-migrate_conversations_rest_plan.md](./manual_008-migrate_conversations_rest_plan.md)  
> Fecha: 2026-07-08

## Stack Docker (chat completo)

Servicios **obligatorios** para texto + imágenes + archivos + bolita azul:

```bash
cd ~/Development/Plone/max-platform
cp .env.example .env   # si no existe
docker compose up -d --build \
  mongo redis max-auth max-api max-realtime max-workers nginx
docker compose ps      # todos healthy
```

| Servicio | Rol en el chat |
|----------|----------------|
| `mongo` | Conversaciones, mensajes, OAuth tokens |
| `redis` | Bus STOMP ↔ workers + notificaciones inbox |
| `max-auth` | Login LDAP / tokens widget |
| `max-api` | REST converses + uploads + descàrregues |
| `max-realtime` | WebSocket STOMP (`/{instance}/ws`) |
| `max-workers` | `persist_message` (text STOMP) + push FCM |
| `nginx` | `:8880` — API + widget + builds JS |

**Volúmenes relevantes:**
- `max_files` → `/data/max-files` en max-api (adjunts missatge)
- `mongo_data` → datos abacus
- Widget JS: montaje `../maxserver/src/max.ui5.js/builds/5.1.12` → `/abacus/build/`

**Rebuild tras cambios código:**
```bash
docker compose build max-api max-workers && docker compose up -d max-api max-workers
# Si tocas nginx o config HTML:
docker compose restart nginx
```

## URLs locales

| Qué | URL |
|-----|-----|
| Widget chat (producción-like) | http://localhost:8880/abacus/dev/chat-widget-test-local.html |
| STOMP 3 paneles (grupo) | http://localhost:8880/abacus/dev/chat-test-group.html |
| API vía nginx | http://localhost:8880/abacus/conversations |
| API directa | http://localhost:8000/abacus/conversations |
| WebSocket STOMP | ws://localhost:8765/abacus/ws |

**Login prueba:** `ulearn.user1` / `UUser1` (LDAP abacus en `.env`)

## Fixes aplicados (2026-07-07/08)

### 1. Bolita azul + temps real (text STOMP)
- **Repo:** `max-platform/packages/max-workers`
- **Fix:** `persist_message` envía `ack` al emisor y `add/message` a los demás (`pack_message_notification`)
- **Tests:** `test_persist_message_sender_ack_peer_add`

### 2. Historial al abrir chat
- **Repo:** `maxserver/src/max.ui5.js`
- **Fix:** flag `historyLoaded` — si STOMP ya añadió mensajes, fuerza `load()` REST al abrir
- **Build:** `builds/5.1.12/maxuichat.js` + `.min.js`

### 3. Enviar imagen/archivo (multipart)
- **Repo:** `max-platform/packages/max-api`
- **Fix:** `POST /conversations/{id}/messages` acepta `multipart/form-data` (`json_data` + `file`)
- **Módulos:** `message_uploads.py`, rutas `GET /messages/{id}/image/*` y `/file/download`
- **Tests:** `test_message_uploads.py`

### 4. Bolita + realtime en uploads REST
- **Repo:** `max-platform/packages/max-api`
- **Fix:** `conversation_events.py` publica Redis inbox tras upload (paritat workers)
- **Tests:** `test_conversation_events.py`

### 5. Descarga de archivos
- **Repo:** `max-platform/packages/max-api`
- **Fix:** `method_override.py` — POST formulario widget → GET + OAuth desde campos ocultos
- **Importante:** middleware **no** parsea `multipart/form-data` (solo `urlencoded`)
- **Tests:** `test_method_override.py`, `test_message_file_download_via_post_form`

### 6. Enviar solo imagen/archivo (sin texto)
- **Repo:** `maxserver/src/max.ui5.js` (`max.uichat.js`)
- **Causa:** botón «Envia» solo se activaba con `#box_chat` (Plone); en widget standalone no
- **Fix:** `chatPostButtons()` + `chatHasAttachment()` — habilita envío con adjunto sin texto
- **Backend:** `content` vacío → usa `filename` como contenido del mensaje
- **Test:** `test_post_message_file_without_text`
- **Widget:** selector `data-literal` corregido a `#maxui-newactivity-chat textarea`

### 7. Error `json_data required` en uploads
- **Causa:** contenedor `max-api` con middleware antiguo que parseaba `multipart/form-data` y vaciaba el body antes del handler
- **Fix:** `method_override.py` solo parsea `application/x-www-form-urlencoded`
- **Acción:** tras cambios en max-api → `docker compose build max-api && docker compose up -d max-api`

### 8. Nuevo grupo no aparece en tiempo real
- **Causa:** `POST /conversations` persistía en Mongo pero no publicaba STOMP `add/conversation` (`o:c`) a los peers
- **Fix:** `publish_conversation_realtime()` en `conversation_events.py`, llamado desde `create_conversation_with_message` cuando `created_new`
- **Widget:** `ReceiveConversation` → `listview.loadConversation()` añade el chat a la lista sin refrescar
- **UX:** ya no abre el chat automáticamente; solo bolita en la lista (`ReceiveConversation` sin `messagesview.show`)
- **UX bolita:** si estás dentro del chat activo, `updateLastMessage` no incrementa `unread_messages` al recibir mensajes
- **Tests:** `test_publish_conversation_realtime_notifies_group_peers`, `test_create_group_conversation_publishes_realtime`

### 9. Borrar grupo no se propaga en tiempo real
- **Causa:** `DELETE /conversations/{id}` borraba en Mongo pero no enviaba STOMP `delete/conversation` (`a:d`, `o:c`)
- **Fix:** `publish_conversation_deleted_realtime()` + `ReceiveDeleteConversation` en widget (`listview.remove`)
- **Si el peer tenía el chat abierto:** vuelve a la lista automáticamente
- **Test:** `test_delete_group_conversation_publishes_realtime`

### 10. Chat 1:1 no reaparece al recibir mensaje tras salir
- **Causa:** al salir se quita la suscripción (`tag: single`); el backend re-suscribía en Mongo pero no enviaba STOMP `add/conversation`; el widget solo actualizaba chats ya en lista
- **Fix API:** `publish_conversation_realtime(..., notify_usernames=resubscribed)` tras mensaje en conversación `single`
- **Fix widget:** `ReceiveMessage` llama `loadConversation` si el chat no está en lista; evita doble bolita si llegan `add/conversation` + `add/message`
- **Test:** `test_reopen_single_tag_publishes_add_conversation`

### 11. Expulsar usuario de grupo no quita el chat en tiempo real
- **Causa:** `DELETE /people/{user}/conversations/{id}` quitaba la suscripción en Mongo pero no enviaba STOMP `delete/conversation` al expulsado
- **Fix:** `publish_conversation_removed_realtime()` → inbox del usuario eliminado; widget ya usa `ReceiveDeleteConversation`
- **Test:** `test_kick_group_participant_publishes_realtime`

### 12. Re-añadir usuario a grupo no muestra el chat en tiempo real
- **Causa:** `POST /people/{user}/conversations/{id}` suscribía en Mongo pero no enviaba STOMP `add/conversation` al nuevo participante
- **Fix:** `publish_conversation_realtime(..., mark_unread=False)` — el grupo aparece sin bolita; bolita solo con mensaje nuevo (`add/message`)
- **Test:** `test_add_group_participant_publishes_realtime`

### 13. Renombrar grupo no se propaga en tiempo real
- **Causa:** `PUT /conversations/{id}` actualizaba Mongo pero no enviaba STOMP `refresh/conversation`
- **Fix:** `publish_conversation_refreshed_realtime()` + `ReceiveRefreshConversation` en widget (recarga nombre en lista y título si está abierto)
- **Test:** `test_rename_group_conversation_publishes_realtime`

## Checklist manual rápido (sign-off chat)

**Sign-off:** 2026-07-09 — revisado y OK (humano). Stack local abacus + widget `chat-widget-test-local.html`.

| # | Prueba | Esperado | Estado |
|---|--------|----------|--------|
| C-1 | user1 envía texto STOMP a user3 | user3 ve bolita + mensaje sin refrescar | ✅ |
| C-2 | user1 abre chat con user3 | Historial completo (no solo STOMP reciente) | ✅ |
| C-3 | user1 envía texto + imagen | 201, imagen visible en el hilo | ✅ |
| C-3b | user1 envía solo imagen/archivo (sin texto) | 201, adjunto visible; sin `json_data required` | ✅ |
| C-4 | user3 recibe imagen sin refrescar | Bolita + preview (texto; imagen si tiene chat abierto) | ✅ |
| C-5 | Descargar PDF del chat | Descarga `decision-plone6-volto.pdf` | ✅ |
| C-6 | Modal grupo (owner) | Rename, add, kick, transfer, leave, delete | ✅ |
| C-7 | user1 crea grupo nuevo | user2/user3 ven el chat en la lista con bolita, sin abrirlo | ✅ |
| C-8 | owner borra grupo | desaparece de la lista de todos sin refrescar | ✅ |
| C-9 | user1 sale del chat 1:1; user2 escribe | user1 ve el chat reaparecer con bolita sin refrescar | ✅ |
| C-10 | owner/admin expulsa a user3 del grupo | user3 pierde el chat de la lista sin refrescar | ✅ |
| C-11 | owner vuelve a añadir a user3 al grupo | user3 ve el grupo en la lista **sin bolita** hasta que llegue un mensaje | ✅ |
| C-12 | owner renombra el grupo | el resto ve el nuevo nombre en la lista sin refrescar | ✅ |

## Tests automáticos

```bash
cd max-platform
# Chat-focused (44 tests)
pytest packages/max-api/tests/test_conversations_rest.py \
  packages/max-api/tests/test_conversation_subscriptions.py \
  packages/max-api/tests/test_conversation_writes.py \
  packages/max-api/tests/test_message_uploads.py \
  packages/max-api/tests/test_conversation_events.py \
  packages/max-api/tests/test_method_override.py \
  packages/max-workers/tests/test_conversations_task.py -q

# Contract smoke abacus (requiere stack + LDAP)
export MAX_TEST_PASSWORD='UUser1'
pytest tests/contract/v3/test_conversations_abacus.py -v
```

## Fuera de alcance chat MVP (no bloquean cierre)

| Tema | Feature / nota |
|------|----------------|
| Avatares rotos en widget | Feature 7 `migrate_blobs_gridfs` |
| FCM push local | Skip sin Firebase (esperado) |
| STOMP 3/3 paneles grupo | Manual M-14 parcial (user4) |
| Smoke PRE hubpre | Diferido global |
