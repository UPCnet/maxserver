# Spec — migrate_blobs_gridfs: Migrar var/avatars + var/repository a GridFS

- **Feature id:** 7
- **Estado del spec:** spec_ready
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Datos pilot local:** `max-platform/data/abacus-var/` (rsync jethro → abacus, ~43 MB avatars + ~36 MB repository)

## 1. Contexto y objetivo

El stack nou (`max-api`) serveix avatars com a **SVG stub** i escriu/llegeix adjunts en un volum Docker de proves (`max_files` → `/data/max-files`) que **només conté dades de test local** (chat C-3/C-5). Els blobs reals de producció viuen a **`var/avatars`** i **`var/repository`** (jethro → `data/abacus-var/`).

Aquesta feature consolida **tot el blob storage** a **GridFS** dins `max_{instance}`:

1. **Ingest** de `data/abacus-var/` (legacy jethro)
2. **Escriptura nova** (avatars POST, adjunts xat/postbox) directament a GridFS — **eliminar** dependència de `FILE_REPOSITORY` / volum `max_files` en local

**Pilot local acordat:** buidar Mongo abacus, re-importar dump net, ingest GridFS des de `data/abacus-var/`. Sense rastre del volum de proves.

## 2. Alcance

### Decisión de almacenamiento (humano 2026-07-09)

| Antes (dev tests) | Después (F7) |
|-------------------|--------------|
| `max_files` volume → `/data/max-files` | **Eliminado** de `docker-compose.yml` local |
| `FILE_REPOSITORY` filesystem | **Sustituido** por GridFS en `max-api` |
| `data/abacus-var/` solo para ingest | Ingest → GridFS; opcional `BLOBS_SOURCE_DIR` solo transición pre-ingest |

**Flujo pilot abacus:**

```bash
# 1. Parar stack, vaciar mongo_data (o drop max_abacus + osiris_abacus)
# 2. Restaurar dump Mongo abacus (como al inicio del proyecto)
# 3. ingest-blobs-to-gridfs.py --source ./data/abacus-var
# 4. Subidas nuevas (chat, postbox, avatar POST) → GridFS directamente
```

### Entra (MVP local abacus)

- Script `ingest-blobs-to-gridfs.py` amb `--dry-run`, comptadors i verificació MD5 pre/post
- GridFS a `max_abacus`: buckets `avatars` i `attachments`
- `max-api`: lectura i **escriptura** blobs via GridFS (avatars + adjunts activitat/missatge)
- Eliminar volum `max_files` i `FILE_REPOSITORY` del compose local; actualitzar `file_storage.py` / `message_uploads.py` / `activity_uploads.py`
- `max-api`: lectura avatars `people` des de GridFS; fallback `BLOBS_SOURCE_DIR` només pre-ingest dev
- **`POST /{instance}/people/{username}/avatar`** — upload ushare; escriu a GridFS
- **`GET .../avatar/mini`** — alias ushare
- Config **`AVATAR_GET_REQUIRES_AUTH`** (default `false`): MVP GET públic; codi preparat per activar GET privat quan clients ho suportin (queixa clients privacitat)
- Tests unitaris + smoke manual widget (`ulearn.user1` avatar real)
- Documentació: reset Mongo pilot + manual `progress/manual_007-migrate_blobs_gridfs.md`

### NO entra (explícito)

- Cutover PRE/PRO ni eliminar rsync de `copy-files.sh` (ops sign-off posterior)
- Avatars **context** Twitter — defer
- Avatars **conversa** — defer MVP
- Ingest massiu 12 tenants PRO — script reutilitzable; execució pilot `abacus`
- Feature 3 Mongo cutover (continua `blocked`)
- **Canvi clients** per avatars GET autenticats (widget `<img>` + ushare) — només flag servidor; clients en feature futura

## 2b. Referencia: qué hay en `data/abacus-var/` (jethro)

| Carpeta | Contenido | Destino F7 |
|---------|-----------|------------|
| `avatars/` | Fotos usuario + `missing-*.png` | GridFS bucket `avatars` |
| `repository/` | Adjuntos timeline legacy (shard per `_id`) | GridFS bucket `attachments` |

El volum `max_files` de proves **no** es parte del modelo final — es descartable al reset Mongo.

## 3. Requisitos funcionales

### Avatars (`var/avatars`)

- **RF-1** — `GET /{instance}/people/{username}/avatar` retorna **PNG** si existeix a GridFS; si no, `missing-people.png`; `Content-Type: image/png`.
- **RF-1a — Auth GET avatar:** MVP `AVATAR_GET_REQUIRES_AUTH=false` (GET públic — widget/app `<img src>`). **POST amb OAuth** (RF-10). Implementació: flag a `config.py` + `require_oauth` condicional al router; quan `true`, 401 sense token (preparat per futur; clients hauran de canviar a fetch+blob o signed URL — queixa clients privacitat imatges públiques).
- **RF-2** — `GET /{instance}/people/{username}/avatar/large` y `GET .../avatar/mini` (ushare): large 250×250; `mini` = alias → mismo PNG 48×48; fallbacks como legacy.
- **RF-3** — L'script d'ingest indexa `avatars/people/{2chars}/{username}` i `avatars/people/large/{2chars}/{username}`; inclou `missing-*.png`.
- **RF-10** — `POST /{instance}/people/{username}/avatar` multipart; redimensiona 48×48 + 250×250; **escriu només GridFS**; OAuth + `modify_avatar`; 201 `{"Image":"updated"}`.

### Adjunts i escriptura (GridFS únic)

- **RF-4** — `GET` adjunts activitat/missatge llegeix **GridFS** `attachments`; fallback `BLOBS_SOURCE_DIR/repository` només dev pre-ingest; 404 si no existeix.
- **RF-5** — Thumbnail `.thumb`: ingerit si existeix al disc; si no, generat en escriptura (com ara `store_activity_file`).
- **RF-11** — `POST` adjunts (activitat multipart, missatge xat multipart) escriu a **GridFS** `attachments` (mateixa clau shard `xx/xx/.../objectId`); **eliminar** escriptura a `FILE_REPOSITORY`.
- **RF-12** — `docker-compose.yml` local: treure `max_files` volume i env `FILE_REPOSITORY`; tests actualitzats a GridFS (mongomock o mongo test container).

### Ingest i operació

- **RF-6** — `ingest-blobs-to-gridfs.py --instance abacus --source data/abacus-var --dry-run` imprimeix recompte fitxers, mida total, col·lisions i **no escriu** a Mongo.
- **RF-7** — Mateix script sense `--dry-run` puja fitxers a GridFS; idempotent (re-run no duplica: upsert per clau + MD5 igual → skip).
- **RF-8** — Post-ingest: `count(GridFS) == count(fitxers disc rellevants)` ±0 per pilot abacus; informe MD5 sample (N=10 fitxers aleatoris).

### Widget / UX

- **RF-9** — Widget `maxUIChat` i `maxUI` mostren avatar real de `ulearn.user1` (no quadrat SVG blau) quan `GET /people/ulearn.user1/avatar` retorna PNG.

## 4. Diseño propuesto

### Paquete / capas

| Capa | Repo | Rol |
|------|------|-----|
| **max-api** | `max-platform/packages/max-api` | Lectura/escriptura GridFS; eliminar FILE_REPOSITORY |
| **Scripts** | `max-platform/scripts/` | `ingest-blobs-to-gridfs.py` |
| **Infra local** | `max-platform/docker-compose.yml`, `.env` | `BLOBS_SOURCE_DIR`, volum opcional |
| **Harness** | `maxserver/specs/`, `progress/` | Spec, manual, tests contract |

> Nota brownfield: `feature_list.json` marca `package: max`; la implementació viu a **max-platform** (mateix patró que features 5, 8).

### GridFS — model de dades

Base de dades: `max_{instance}` (mateix que la resta de max-api).

| Bucket (`collection` prefix) | Origen disc | Clau GridFS (`filename`) | Metadata |
|------------------------------|-------------|--------------------------|----------|
| `avatars` | `var/avatars/people/...` | `people/{size}/{2c}/{username}` — `size` buit o `large` | `kind=avatar`, `entity=people`, `username`, `size`, `md5` |
| `avatars` | `var/avatars/missing-*.png` | `missing/{basename}` | `kind=avatar`, `entity=missing` |
| `attachments` | `var/repository/xx/xx/.../id` | `{xx}/{xx}/.../{id}` (path relatiu sense prefix) | `kind=attachment`, `activity_id`, `md5`, `has_thumb` |

Índex recomanat: `fs.files` per `{metadata.kind, metadata.username}` (avatars) i `{metadata.activity_id}` (attachments).

### Layout legacy (referència codi)

Avatar folder (`src/max/max/utils/image.py`):

```text
{avatar_folder}/people/{ul}/{username}           # 48×48
{avatar_folder}/people/large/{ul}/{username}     # 250×250
```

Repository (`max-api/file_storage.py` — mateix que `activity.py`):

```text
{file_repository}/{o0}/{o1}/{o2}/{o3}/{o4}/{o5}/{last12}
{file_repository}/.../{last12}.thumb              # imatges
```

### max-api — mòduls nous

| Fitxer | Responsabilitat |
|--------|-----------------|
| `src/max_api/gridfs_storage.py` | read/write GridFS, store_attachment, store_avatar |
| `src/max_api/file_storage.py` | Delegar a gridfs_storage (deprecar filesystem write) |
| `src/max_api/routers/people.py` | avatar GET/POST + flag `AVATAR_GET_REQUIRES_AUTH` |
| `src/max_api/routers/activities.py` | GET adjunts des de GridFS |
| `src/max_api/message_uploads.py` | Escriptura missatge xat → GridFS |
| `src/max_api/config.py` | `blobs_source_dir`, `avatar_get_requires_auth: bool = False` |

### Configuració local (`.env` / compose)

```env
# Solo transición pre-ingest (opcional)
BLOBS_SOURCE_DIR=/data/abacus-var

# Privacidad avatars — MVP false (GET público); true cuando clients soporten auth en <img>
AVATAR_GET_REQUIRES_AUTH=false
```

```yaml
# max-api volumes — SIN max_files
volumes:
  - ./data/abacus-var:/data/abacus-var:ro   # pre-ingest fallback
```

Ordre de lectura adjunts (RF-4):

1. GridFS `attachments`
2. `BLOBS_SOURCE_DIR/repository` (només dev abans d'ingest)
3. 404

Ordre de lectura avatars (RF-1):

1. GridFS `avatars` (people + size)
2. `BLOBS_SOURCE_DIR/avatars` (dev sense ingest)
3. `missing-people.png` (GridFS o disc)

### Contracte API (sense canvis d'URL)

| Mètode | Ruta | Canvi |
|--------|------|-------|
| `GET` | `/{instance}/people/{username}/avatar` | PNG real (abans SVG stub) |
| `GET` | `/{instance}/people/{username}/avatar/large` | **Nova ruta** a max-api (paritat legacy) |
| `GET` | `/{instance}/activities/{id}/file/download` | Llegeix GridFS si cal |
| `GET` | `/{instance}/activities/{id}/image/full` | Idem |
| `GET` | `/{instance}/activities/{id}/image/thumb` | Idem |

Headers: avatar GET sense OAuth si `AVATAR_GET_REQUIRES_AUTH=false`; amb OAuth si `true`. POST avatar sempre OAuth. Adjunts activitat/missatge **amb OAuth** (com ara).

### Script ingest

Ubicació: `max-platform/scripts/ingest-blobs-to-gridfs.py`

```bash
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

# Només avatars
python scripts/ingest-blobs-to-gridfs.py --instance abacus --source ./data/abacus-var --only avatars
```

Sortida esperada: resum `{avatars: N, attachments: M, skipped: K, errors: 0}`.

### Comportamiento UI esperado

| Estado | Qué ve el usuario |
|--------|-------------------|
| Post-ingest | Avatars reals a llista de xats, participants i timeline |
| Sense avatar | PNG `missing-people.png` (silueta grisa legacy) |
| Error Mongo | Fallback disc si `BLOBS_SOURCE_DIR` muntat; sinó missing PNG |
| Adjunt legacy | Descàrrega/imatge correcta des de GridFS |

## 5. Criterios de aceptación

- [ ] `ingest-blobs-to-gridfs.py` amb `--dry-run` i ingest real documentats (RF-6, RF-7)
- [ ] Comptador GridFS == fitxers disc pilot abacus (RF-8)
- [ ] `GET /abacus/people/ulearn.user1/avatar` retorna PNG (no SVG) post-ingest (RF-1, RF-9)
- [ ] `GET /abacus/people/ulearn.user1/avatar/large` i `/avatar/mini` retornen PNG o fallback (RF-2)
- [ ] `POST /abacus/people/{user}/avatar` con OAuth — upload desde ushare (RF-10)
- [ ] Activitat amb adjunt legacy a `repository/` es descarrega via API post-ingest (RF-4)
- [ ] Upload nou xat/postbox escriu i llegeix des de GridFS (RF-11) — sense `max_files`
- [ ] `docker-compose.yml` sense volum `max_files` (RF-12)
- [ ] Flag `AVATAR_GET_REQUIRES_AUTH` documentat; default `false` (RF-1a)
- [ ] Tests unitaris `test_gridfs_storage.py`, `test_avatar_reads.py` verds
- [ ] `./init.sh` verd (ratchet maxserver)
- [ ] Manual `progress/manual_007-migrate_blobs_gridfs.md` amb smoke local

## 6. Plan de tests

| RF | Unit (`max-api/tests/`) | Verificación manual |
|----|-------------------------|---------------------|
| RF-1 | `test_avatar_reads.py::test_get_user_avatar_from_gridfs` | Widget: avatar user1 a llista xats |
| RF-2 | `test_avatar_reads.py::test_large_fallback` | curl avatar/large |
| RF-3 | `test_ingest_blobs.py::test_ingest_avatars_paths` | — |
| RF-4 | `test_gridfs_storage.py::test_read_attachment_fallback_chain` | Descàrrega PDF activitat legacy |
| RF-5 | `test_gridfs_storage.py::test_thumb_from_gridfs` | thumb URL activitat imatge |
| RF-6–8 | `test_ingest_blobs.py::test_dry_run_counts`, `test_idempotent` | Script dry-run abacus |
| RF-9 | — | `chat-widget-test-local.html` + timeline widget |

**Contract test opcional (post-MVP):** ampliar `tests/contract/v3/test_phase_c_abacus.py` amb HEAD avatar PNG.

## 7. Mapa tests legacy → nous

| Legacy (`test_avatars.py`) | RF | Estat MVP |
|----------------------------|-----|-----------|
| `test_get_user_avatar` | RF-1 | Portar |
| `test_get_user_avatar_large` | RF-2 | Portar |
| `test_get_user_avatar_large_missing_*` | RF-2 | Portar fallback |
| `test_upload_user_avatar` | RF-10 | Portar |
| `test_get_context_twitter_*` | — | **Defer** (Twitter) |
| `test_get_conversation_avatar_*` | — | **Defer** fase 2 |

| Legacy (`test_files.py`) | RF | Estat MVP |
|--------------------------|-----|-----------|
| GET download activitat | RF-4 | Portar lectura GridFS |

## 8. Dependències

| Feature | Relació |
|---------|---------|
| **3 migrate_mongo** | rsync `var/` a PRE/PRO; GridFS **substitueix** rsync només després sign-off ops |
| **5 migrate_apps** | max-api, nginx, `FILE_REPOSITORY` ja operatius |
| **8 migrate_conversations_rest** | Uploads xat passen a GridFS (RF-11); re-validar C-3/C-5 post-reset Mongo |
| **Chat MVP** | RF-9 tanca gap «avatars rotos» documentat a `manual_chat_widget_local.md` |

## 9. Riesgos / preguntas abiertas

- [x] **G-1 — OAuth avatar:** MVP GET públic (`AVATAR_GET_REQUIRES_AUTH=false`); POST OAuth; flag per privatitzar quan clients ho permetin (queixa clients).
- [ ] **G-2 — Mida GridFS:** abacus ~80 MB — trivial.
- [ ] **G-3 — Reset Mongo pilot:** buidar `mongo_data`, re-importar dump, ingest — descarta `max_files` de proves.
- [ ] **G-4 — `copy-files.sh`:** no eliminar rsync fins sign-off ops PRE/PRO.

## 10. Verificación local (abacus)

**Prerequisits:** stack Docker up; `data/abacus-var/` poblats; **Mongo abacus net** (reset + re-import recomanat).

```bash
cd max-platform

# 0. (Opcional) Reset Mongo abacus — descarta uploads de prova a max_files
docker compose down
docker volume rm max-platform_mongo_data   # o mongorestore sobre DB buida
# ... restaurar dump abacus com al pilot inicial ...
docker compose up -d mongo max-auth max-api ...

# 1. Ingest
python scripts/ingest-blobs-to-gridfs.py --instance abacus --source ./data/abacus-var --dry-run
python scripts/ingest-blobs-to-gridfs.py --instance abacus --source ./data/abacus-var

# 2. Smoke API
curl -sI http://localhost:8880/abacus/people/ulearn.user1/avatar | grep -i content-type
# Esperat: image/png

# 3. Widget + upload xat (ara a GridFS, no max_files)
open http://localhost:8880/abacus/dev/chat-widget-test-local.html
```

**Fitxers de prova coneguts:**

| Recurs | Path local |
|--------|------------|
| Avatar user1 | `data/abacus-var/avatars/people/ul/ulearn.user1` |
| Missing fallback | `data/abacus-var/avatars/missing-people.png` |
| Repository shard | `data/abacus-var/repository/{xx}/{yy}/...` |
