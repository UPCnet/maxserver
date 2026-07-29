# Guard (spec) — feature 7 `migrate_blobs_gridfs`

**Veredicto:** APPROVED

## Resumen

El spec define amb claredat la separació d’autenticació avatar GET públic (paritat legacy nginx/Pyramid) vs adjunts d’activitat amb OAuth, el model GridFS multi-tenant (`max_{instance}`), idempotència d’ingest per clau + MD5 i la cadena de fallback sense canviar URLs v3. No hi ha forats CRITICAL/HIGH oberts sense mitigació documentada; resten recomanacions MEDIUM per al implementer (enumeració d’usuaris en avatar públic, política MD5 mismatch, límits de mida i sanitització `username`).

## Hallazgos

| ID | Severidad | OWASP | Hallazgo | Ubicación en spec | Recomendación |
|----|-----------|-------|----------|-------------------|---------------|
| G-S1 | MEDIUM | A01 | Avatar GET públic (RF-1) no exigeix explícitament **no** fer lookup `users` abans de servir: legacy retorna sempre 200 + PNG (real o `missing-people.png`); max-api actual fa `_get_user` → 404 i permet enumeració d’usuaris | RF-1, RF-2, §149; G-1 | Afegir a RF-1/§4: endpoint públic **sense** comprovació d’existència a `users`; usuaris inexistents → `missing-people.png` (200), no 404 |
| G-S2 | MEDIUM | A03 | `username` del path s’usa per construir clau GridFS `people/{size}/{2c}/{username}` sense contracte de validació (rebutjar `/`, `..`, bytes de control; lookup per clau literal, no concatenació de path de disc) | RF-3, §GridFS, `avatar_reads.py` planificat | Afegir nota §5: `username` escalar legacy (regex o allowlist); clau GridFS només per plantilla fixa, mai `os.path.join` amb input lliure |
| G-S3 | MEDIUM | A08 | RF-7 defineix skip si clau + MD5 igual, però no política si **mateixa clau, MD5 diferent** (re-ingest després de canvi al disc, corrupció, atac a script) | RF-6, RF-7, RF-8 | Documentar: `--dry-run` llista conflictes clau/MD5; ingest real → `overwrite` amb log o `error` (triar un); post-ingest RF-8 detecta discrepàncies |
| G-S4 | MEDIUM | A04 | Sense límits de mida a ingest ni lectura API: adjunts legacy poden ser grans; `read_blob()` en memòria + avatar públic sense rate limit → risc DoS local/PRE | RF-4, RF-6, G-2 | Afegir límits MVP: avatar ingest ≤ 5 MB; adjunt ingest configurable (p. ex. 50 MB pilot); API retorna 413 o trunca thumb; rate limit avatar públic com a `debt` PRE |
| G-S5 | LOW | A05 | No s’exigeix que errors HTTP/logs del script/API **no** incloguin `BLOBS_SOURCE_DIR`, paths absoluts de `--source` ni URIs Mongo | §4, script ingest | Respostes API: 404/410 genèriques; script: resum agregat, paths relatius al `--source` només en mode verbose/debug |
| G-S6 | LOW | A01 | Adjunts activitat: spec diu OAuth «com ara» (§149) però legacy exigeix ACL de context (`test_get_file_activity_file_with_context_not_allowed_user` → 403); fora MVP F7 però no regressió nova | RF-4, §149 | [INFO] Mantenir OAuth; documentar deute ACL activitat a feature separada si PRE ho exigeix |
| G-S7 | INFO | A07 | Ingest CLI `--mongo-uri` sense requisit de credencials/rol mínim per PRO (escriptura GridFS) | §Script ingest | Checklist PRE: usuari Mongo dedicat, només `max_{instance}` + buckets `avatars`/`attachments`; URI via secret, no argv en logs |
| G-S8 | INFO | A09 | G-1 (OAuth avatar) encara amb checkbox obert tot i decisió MVP documentada | §9 G-1 | Tancar G-1 amb sign-off guard: GET públic acceptat (paritat `test_get_user_avatar_unauthenticated`) |

## Checklist de diseño

- [x] Modelo de permisos explícito: avatar GET públic vs adjunts amb OAuth (RF-1, §149)
- [x] Decisió G-1 documentada (avatar sense OAuth, paritat legacy)
- [x] Aïllament tenant Mongo `max_{instance}` (§GridFS)
- [x] Buckets separats `avatars` / `attachments` (§GridFS)
- [x] Contracte API v3 inalterat (URLs, §Contracte API)
- [x] Idempotència ingest per clau + MD5 skip (RF-7)
- [x] Verificació integritat MD5 post-ingest (RF-8)
- [x] Cadena fallback sense exposar paths a clients (GridFS → FILE_REPOSITORY → BLOBS_SOURCE_DIR → 404/missing)
- [x] Adjunts resolts per `activity_id` (ObjectId), no per path arbitrari d’API (RF-4)
- [ ] Avatar públic sense enumeració d’usuaris (200 + missing per inexistents) ← G-S1
- [ ] Validació/sanitització `username` per clau GridFS ← G-S2
- [ ] Política MD5 mismatch en re-ingest ← G-S3
- [ ] Límits de mida fitxer ingest/API ← G-S4
- [ ] Errors/logs sense paths interns ← G-S5

## Análisis focalizado (àrees sol·licitades)

### Avatar GET públic vs OAuth

| Aspecte | Legacy | Spec F7 | Avaluació |
|---------|--------|---------|-----------|
| Auth | `getUserAvatar` sense `permission=` (`avatars.py:62-63`) | RF-1, §149: sense OAuth obligatori | OK — paritat explícita |
| Test | `test_get_user_avatar_unauthenticated` → 200 | §7 mapa tests | OK |
| max-api actual | `require_oauth` al stub (`people.py:291`) | Canvi planificat `avatar_reads` | Cal treure `Depends(require_oauth)` |
| Enumeració | No consulta `users`; sempre PNG | RF-1 no ho prohibeix explícitament | G-S1 — afegir requisit |

**Decisió guard:** avatar GET públic és acceptable (superfície semi-pública legacy, widgets sense token). Cal evitar 404 per `username` inexistent i valorar rate limiting PRE (G-S4, no bloquejant MVP local).

### MD5 / idempotència ingest

- RF-6 `--dry-run`: recompte + «col·lisions» — **definir** col·lisió (clau duplicada al disc, clau existent GridFS amb MD5 diferent).
- RF-7: upsert per clau; skip si MD5 igual — correcte per re-runs segurs.
- Metadata `md5` a `fs.files` — adequat per verificació migració (no per seguretat criptogràfica; MD5 com a checksum operatiu és acceptable en brownfield).
- RF-8: mostreig N=10 — bon control post-ingest.

**Gap:** política overwrite vs fail en mismatch (G-S3).

### No exposar paths interns

- API: claus GridFS i `BLOBS_SOURCE_DIR` són internals; el contracte v3 només exposa `/{instance}/people/{username}/avatar` i `/{instance}/activities/{id}/…` — correcte.
- Risc residual: missatges d’error o tracebacks amb path de disc/Mongo; script amb llistat de fitxers — G-S5.
- `username` amb `../` no ha de resoldre fora del bucket (G-S2).

### Mida fitxers

- Pilot abacus ~80 MB (G-2) — trivial.
- PRO 12 tenants: batch ingest mencionat; sense límit per fitxer ni memòria API.
- Avatars legacy redimensionats 48×48 / 250×250 (upload POST); fitxers ingerits poden ser PNG arbitraris del disc.
- Adjunts: PDF/imatges grans via `read_activity_blob` / futur `read_blob` GridFS — carrega completa en RAM.

**Recomanació:** límits a ingest + resposta 413; streaming GridFS com a millora `debt` si fitxers > llindar.

### Accés Mongo GridFS

| Control | Spec | Estat |
|---------|------|-------|
| Tenant | `max_{instance}` | OK |
| Lectura API | `gridfs_storage.py` via `max_db(instance)` | OK — no cross-tenant si `instance` ja validat al stack |
| Escriptura | Script ops `ingest-blobs-to-gridfs.py` | OK pilot; G-S7 per PRO |
| Lookup avatar | Clau derivada de `username` + `size` | Cal G-S2 |
| Lookup adjunt | Clau des de `activity_id` (layout ObjectId) | OK — no input path lliure |
| Índexs | `metadata.kind`, `metadata.username`, `metadata.activity_id` | OK rendiment + queries acotades |

## Cobertura vs legacy

| Vector | Legacy | Spec F7 | Estado |
|--------|--------|---------|--------|
| GET avatar sense auth | Públic | RF-1, §149 | OK |
| GET avatar sense user DB | Sempre 200 + missing | Implícit per fallback PNG | G-S1 |
| GET adjunt amb ACL context | OAuth + permís context | OAuth només (com ara max-api) | G-S6 INFO |
| Layout disc → GridFS | `image.py`, `file_storage.py` | §Layout legacy | OK |
| Filesystem rsync | `copy-files.sh` | Explicitament NO eliminar (G-4) | OK |

## Cambios requeridos (si aplica)

Cap bloquejant per a `spec_ready`. Recomanacions no bloquejants per incorporar al spec (passada menor) o al implementer:

1. **G-S1:** RF-1 — avatar públic retorna 200 + `missing-people.png` per `username` inexistent; eliminar lookup obligatori a `users`.
2. **G-S2:** Validació `username` abans de clau GridFS; prohibir components de path.
3. **G-S3:** Política MD5 mismatch documentada a RF-7 + sortida dry-run.
4. **G-S4:** Límits de mida màxims ingest/API (valors numèrics al spec o §9).
5. **G-S5:** Errors genèrics sense paths de configuració.
6. **G-S8:** Marcar G-1 com a tancat amb sign-off guard (GET públic acceptat).
