# Manual — 6-migrate_workers_plan (smoke local abacus)

## Prerequisitos

```bash
cd max-platform
docker compose up -d --build max-api max-auth max-workers max-realtime redis mongo nginx
curl http://localhost:8770/health   # max-workers OK
curl http://localhost:8000/health   # max-api OK
```

- `[abacus] restricted_user_token` en `config/instances.ini.dev` = token de `osiris_abacus.tokens` (user `restricted`)
- Workers usan **siempre** `restricted_user` + ese token (paritat maxbunny); no los tokens de user1/user2

## M-1 Conversación ✅

1. Abrir `http://localhost:8880/abacus/dev/chat-test-local.html`
2. Login OAuth + enviar mensaje STOMP (user1 ↔ user2)
3. Verificar: mensaje persistido en Mongo + ack STOMP al peer
4. Tras persist: `chat:abacus:{convId}:notify` → `notify_chat` (FCM skip si sin Firebase)

```bash
docker compose logs max-workers --tail 30 | grep -E 'persist_message|notify_chat|push'
# persist_message succeeded + notify_chat skipped (firebase not configured)
```

## M-2 Push FCM actividad

Sin credencial Firebase local → `notify_activity` status `skipped` (esperado).

**Importante:** canal Redis = `activity:{tenant}:{hash}` (tres segmentos, no dos).

```bash
docker compose exec -T redis redis-cli PUBLISH 'activity:abacus:TESTHASH' '{"routing_key":"TESTHASH.activity","body":{"a":"a","o":"a","u":{"u":"ulearn.user1","d":"User1"},"d":{"id":"abc","text":"hola #pushdebug"},"i":"abacus"}}'
docker compose logs max-workers --tail 10 | grep notify_activity
# notify_activity succeeded: status skipped, reason firebase not configured
```

Con Firebase: montar `cloudapis.ini` + `FIREBASE_FILE_PATH` en max-workers.

## M-3 syncacl

Usar una URL de contexto **real** de Mongo (el ejemplo `localhost/.../COMUNITAT` no existe → 404).

```bash
# Obtener URL de un contexto existente
docker compose exec -T mongo mongosh max_abacus --quiet --eval 'db.contexts.findOne({}, {url:1})'

# Publicar evento syncacl (una sola línea; no usar \ continuations)
docker compose exec -T redis redis-cli PUBLISH 'syncacl:abacus' '{"tenant":"abacus","user":{"username":"ulearn.user2"},"data":{"context":"https://abacuspre.beta.upcnet.es/corporativa-abacus","tasks":{"subscribe":true,"grant":["read"]}}}'
docker compose logs max-workers --tail 10 | grep process_acl
# process_acl succeeded: tasks subscribe, +read
```

Verificar REST (token `restricted` de instances.ini):

```bash
curl -s -H "X-Oauth-Token: <restricted_user_token>" -H "X-Oauth-Username: restricted" -H "X-Oauth-Scope: widgetcli" "http://localhost:8000/abacus/people/ulearn.user2" | jq '.subscribedTo'
```

## M-4 Tests automáticos ✅

```bash
pytest packages/max-workers/tests -q          # 34 passed
pytest packages/max-api/tests/test_workers_support.py -q  # 5 passed
```

## Notas ops

- `restricted_user_token` de `instances.ini` se usa directamente (RN-14); bypass solo si token vacío
- PRE smoke FCM real: requiere credencial Firebase staging + device token registrado
- **maxtweety (RF-8): fuera de alcance** — no se usa en producción; no se migra del entorno antiguo al nuevo
