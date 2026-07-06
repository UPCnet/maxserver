# Upload fitxer/imatge al postbox — pla d'implementació

> Widget legacy (`max.client.js`) ja envia multipart; max-api 0.3.0 encara rebutja `objectType` ≠ `note`.

## Contracte widget (no canviar)

```
POST /{instance}/people/{username}/activities
Content-Type: multipart/form-data

json_data = {"object":{"objectType":"image|file","content":"...","mimetype":"..."},"contexts":[...]}
file      = <blob>
```

Headers OAuth igual que la resta: `X-Oauth-Token`, `X-Oauth-Username`, `X-Oauth-Scope: widgetcli`.

Implementació client: `MaxClient.addActivity` → `POSTFILE` amb `FormData`.

## Com ho fa el legacy (referència)

`max/max/request.py` → extreu `json_data` + injecta `file` al payload.  
`max/max/models/activity.py` → `process_file()`:

1. Guarda bytes a `file_repository/{xx/xx/.../objectId}` (layout per `_id`)
2. Imatge: genera `.thumb` JPEG 400×400
3. Omple `object.fullURL` i `object.thumbURL` (paths relatius API)
4. Descàrrega: `GET /activities/{id}/file/download` | `/image/full` | `/image/thumb`

Algunes comunitats tenen `uploadURL` extern (Plone) — fora MVP local.

## MVP max-api (feature 5)

### Endpoints

| Mètode | Ruta | Acció |
|--------|------|-------|
| `POST` | `/people/{user}/activities` | Acceptar `multipart/form-data` **o** JSON note (com ara) |
| `GET` | `/activities/{id}/file/download` | Bytes + `Content-Type` |
| `GET` | `/activities/{id}/image/full` | Imatge original |
| `GET` | `/activities/{id}/image/thumb` | Thumbnail (ja stub; passar a real) |

### Storage — **decisió: opció A (filesystem legacy)**

**Aprovat** per local abacus, PRE i PRO. GridFS queda per feature 7 quan calgui migració massiva; fins llavors llegim/escriuem al mateix layout que Pyramid.

| Entorn | `FILE_REPOSITORY` | Notes |
|--------|-------------------|-------|
| **Local** | `/data/max-files` (volume Docker) | Montar dump PRE si existeix blobs; uploads nous mateix path |
| **PRE** | Path ops everdell (p.ex. `/var/max/files`) | Mateix disc/volume que legacy MAX del tenant |
| **PRO** | Idem per datacenter | Rollback nginx no toca blobs; paritat llegida per activitats antigues |

Implementació:

- Variable `.env`: `FILE_REPOSITORY=/data/max-files`
- Volume Docker al compose (`max-api` + nginx si serveix estàtics)
- Algorisme de directoris **idèntic** a `activity.py` (regex 7×2 chars + 12 de `_id`)
- Thumbnail imatge: `.thumb` JPEG 400×400 al mateix directori

**Per què A i no GridFS ara:** activitats existents a Mongo apunten a paths filesystem; PRE/PRO ja tenen els blobs en disc. Opció A = zero migració de dades per llegir PDFs/imatges vells; feature 7 serà opt-in per tenant.

~~Opció B — GridFS~~ → diferit a feature 7 `migrate_blobs_gridfs`.

### Validacions

- `objectType` ∈ `{note, file, image}`
- Mida màxima (nginx `client_max_body_size 500M` + límit app)
- Permís `write` al context (mateix que POST note)
- MIME: confiar en `mimetype` del client per MVP; magic bytes després

### Serializer widget

Activitat retornada ha d'incloure:

```json
"object": {
  "objectType": "file",
  "content": "text opcional",
  "filename": "test.pdf",
  "mimetype": "application/pdf",
  "fullURL": "/activities/{id}/file/download"
}
```

Imatge: afegir `thumbURL`.

## Ordre d'implementació

1. Parser multipart a `POST /people/{user}/activities` (FastAPI `UploadFile` + `Form(json_data)`)
2. `activity_writes.store_upload()` — escriure disc + metadades Mongo
3. GET download/full/thumb
4. Contract test: POST amb fitxer petit + GET thumb
5. Prova manual widget: «Afegir arxiu» / «Afegir imatge»

## Dependències nginx

Upload grans requereix `client_max_body_size 500M` al vhost MAX (ja al template legacy). En dev local (ports directes) cal límit equivalent a uvicorn/starlette si cal.

Veure: [`nginx-stack-modern-plan.md`](nginx-stack-modern-plan.md)

## Fora d'abast MVP

- `uploadURL` extern per context Plone
- Migració massiva blobs PRE → GridFS (feature 7)
- Upload a converses/xat (feature 4/6)
