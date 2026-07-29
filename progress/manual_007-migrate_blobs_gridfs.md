# Manual — feature 7 `migrate_blobs_gridfs` (smoke local abacus)

## Prerequisitos

- Stack `max-platform` con Docker
- Datos pilot: `max-platform/data/abacus-var/{avatars,repository}/` (rsync jethro)
- Mongo abacus con dump importado (reset recomendado para descartar uploads de prueba antiguos)

## 1. Levantar stack

```bash
cd max-platform
docker compose build max-api
docker compose up -d mongo max-auth max-api
```

Verificar env en `max-api`:

- `BLOBS_SOURCE_DIR=/data/abacus-var`
- `AVATAR_GET_REQUIRES_AUTH=false`

## 2. Ingest GridFS

```bash
cd max-platform

# Dry-run
python scripts/ingest-blobs-to-gridfs.py \
  --mongo-uri mongodb://localhost:27018 \
  --instance abacus \
  --source ./data/abacus-var \
  --dry-run

# Ingest real
python scripts/ingest-blobs-to-gridfs.py \
  --mongo-uri mongodb://localhost:27018 \
  --instance abacus \
  --source ./data/abacus-var
```

Solo avatars:

```bash
python scripts/ingest-blobs-to-gridfs.py \
  --instance abacus \
  --source ./data/abacus-var \
  --only avatars
```

## 3. Smoke API (curl)

```bash
# Avatar PNG (HEAD o GET)
curl -sI http://localhost:8880/abacus/people/ulearn.user1/avatar | grep -i content-type
# Esperado: image/png

# Alternativa GET explícita
curl -s -o /dev/null -w "%{http_code} %{content_type}\n" \
  http://localhost:8880/abacus/people/ulearn.user1/avatar
# Esperado: 200 image/png

curl -sI http://localhost:8880/abacus/people/ulearn.user1/avatar/large | grep -i content-type
curl -sI http://localhost:8880/abacus/people/ulearn.user1/avatar/mini | grep -i content-type

# Usuario sin avatar → missing-people.png
curl -sI http://localhost:8880/abacus/people/noexiste.user/avatar | grep -i content-type
```

## 4. POST avatar (OAuth)

```bash
TOKEN="<oauth_token_messi>"
curl -X POST http://localhost:8880/abacus/people/messi/avatar \
  -H "Authorization: Bearer $TOKEN" \
  -F "image=@/ruta/a/foto.png"
# Esperado: 201 {"Image":"updated"}
```

## 5. Widget / chat

1. Abrir `chat-widget-test-local.html` (ver `docs/local-urls.md`)
2. Lista de conversaciones: avatar real de `ulearn.user1` (no silueta SVG)
3. Enviar imagen en chat → descarga/visualización OK (GridFS, sin `max_files`)

## 6. Adjunto legacy

1. Identificar actividad con adjunto en `data/abacus-var/repository/`
2. Tras ingest, GET download vía API debe devolver bytes correctos

## Checklist manual

| ID | Verificación | OK |
|----|--------------|-----|
| G-1 | Ingest dry-run sin errores | ✓ |
| G-2 | Ingest real: contadores razonables | ✓ |
| G-3 | GET avatar `ulearn.user1` → PNG | ✓ |
| G-4 | GET avatar/large y /mini → PNG | ✓ |
| G-5 | Widget muestra avatars reales | ✓ |
| G-6 | Upload chat imagen → OK post-ingest | ✓ |
| G-7 | `docker-compose.yml` sin volumen `max_files` | ✓ |
| G-8 | Re-ejecutar ingest → skipped (idempotente MD5) | ✓ |

## Reset Mongo pilot (recomendado tras pruebas chat en max_files)

**Orden:** wipe → **restore dump** → ingest GridFS. Sin restore, Mongo queda vacío (solo GridFS).

```bash
cd max-platform
docker compose down
docker volume rm max-platform_mongo_data

cd ~/Development/Plone/maxserver
./scripts/migrate-mongo/restore-archive.sh --archive ~/Downloads/mongodbmax-pre-20260629 --instance abacus --docker

cd ~/Development/Plone/max-platform
docker compose up -d mongo max-auth max-api
python scripts/ingest-blobs-to-gridfs.py --instance abacus --source ./data/abacus-var
docker compose build max-api && docker compose up -d max-api
```

Verificar restore:

```bash
docker exec max-platform-mongo-1 mongosh --quiet max_abacus --eval 'print("users", db.users.countDocuments({}), "conversations", db.conversations.countDocuments({}), "messages", db.messages.countDocuments({}))'
# Esperado: users ~1000+, conversations/messages > 0
```

### Sincronizar token servicio (obligatorio para enviar mensajes STOMP)

Tras restore, el `restricted_user_token` de `config/instances.ini.dev` **debe existir** en `osiris_abacus.tokens` (user `restricted`). Si no, `max-workers` falla con **401** y no hay check verde.

**Opción A — token del dump (recomendado):**

```bash
# Copia el token (sin mostrarlo en logs públicos) y pégalo en [abacus] restricted_user_token
docker exec max-platform-mongo-1 mongosh --quiet osiris_abacus --eval 'print(db.tokens.findOne({username:"restricted"},{token:1,_id:0}).token)'

# Edita config/instances.ini.dev → [abacus] restricted_user_token = <token>
docker compose restart max-workers max-api
```

**Opción B — bypass (dev rápido):** vacía `restricted_user_token` en `[abacus]` (workers usarán `token-bypass`) y reinicia `max-workers`.

Verificar:

```bash
docker compose logs max-workers --tail 20 | grep persist_message
# Debe aparecer "201" o "200", NO "401"
```
