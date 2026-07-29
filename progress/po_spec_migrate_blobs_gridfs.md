# Product Owner (spec) — feature 7

**Veredicto:** APPROVED

## Resumen

El spec `migrate_blobs_gridfs` delimita correctament el MVP local **abacus** (ingest des de `data/abacus-var/`, smoke widget `ulearn.user1`), separa explícitament **`var/repository`** (adjunts legacy d'activitat → GridFS) de **`FILE_REPOSITORY`** (uploads nous de xat/postbox → filesystem), i no barreja el cutover Mongo/rsync de **feature 3** (bloquejada) amb la consolidació GridFS. No contradiu cap `RN-n` existent a `DOMAIN.md`; les regles de persistència i servici de blobs s'incorporaran al domini al Modo D post-review.

## Trazabilidad RF → RN

| RF | RN / regla | Estado |
|----|------------|--------|
| RF-1 | RN-1 matisada: avatar GET **públic** sense OAuth — excepció legacy documentada (G-1); no afecta clients autenticats `widgetcli` | OK (proposada RN-28 Modo D) |
| RF-2 | — (paritat legacy `avatar/large`; fora abast OAuth RN-1) | OK |
| RF-3 | Instància MAX → DB `max_{instance}` (glossari §1) | OK |
| RF-4 | RN-16 (adjunts activitat sense límit mida); separació `var/repository` legacy vs `FILE_REPOSITORY` nous — **nova RN proposada** | OK (proposada RN-27) |
| RF-5 | RN-16 (thumb adjunt imatge); paritat `store_activity_file` | OK |
| RF-6 | Instància MAX; aïllament tenant `max_abacus` | OK |
| RF-7 | — (idempotència ingest; regla operativa, no contradició domini) | OK |
| RF-8 | — (verificació pilot; criteri acceptació MVP) | OK |
| RF-9 | RN-3 / RN-18..RN-20 (widget mostra participants amb avatar real; UX xat) | OK |

**RN proposades per Modo D (blobs):**

| RN proposada | Enunciat (esbós) | RF |
|--------------|------------------|-----|
| RN-27 | Blobs històrics (`var/avatars`, `var/repository`) consolidables a GridFS per instància; uploads nous de xat/postbox **no** migren — romanen a `FILE_REPOSITORY` | RF-4, §2 NO entra |
| RN-28 | `GET /people/{username}/avatar` (+ `/large`) és endpoint públic sense OAuth obligatori (paritat legacy nginx) | RF-1, RF-2, G-1 |
| RN-29 | Cadena lectura adjunts activitat: GridFS `attachments` → `FILE_REPOSITORY` → `BLOBS_SOURCE_DIR/repository` (dev) → 404 | RF-4, §4 ordre lectura |

## Criteris d'auditoria (sol·licitats)

### Coherència RN

| Àrea | Resultat |
|------|----------|
| OAuth / auth | RF-1 excepció pública documentada (G-1); adjunts activitat mantenen OAuth (§4 headers) — coherent amb RN-1/2 per recursos autenticats |
| Activitat / adjunts | RF-4/5 no alteren RN-16 (sense límit mida); només canvia backend de lectura |
| Xat / converses | Uploads nous xat explícitament **fora** (§2); dependència feature 8 només per `max_files` existent — coherent amb RN-7 |
| Multi-tenant | GridFS a `max_{instance}` — alineat glossari **Instància MAX** |
| Tokens | No barreja push tokens OAuth (excepció DOMAIN §6) |

### Alcance MVP local abacus

| Element | Spec | Verdict |
|---------|------|---------|
| Pilot | `data/abacus-var/`, tenant `abacus` | OK |
| PRE/PRO cutover | §2 NO entra; checklist PRE diferit §9 | OK |
| Ingest massiu 12 tenants | Script reutilitzable; execució només abacus | OK |
| Smoke | `ulearn.user1` avatar + 1 adjunt legacy + widget | OK |
| `feature_list.json` acceptance «tenant pilot PRE» | Spec MVP local; PRE deferit ops (patró features 4/5/6) | INFO — veure PO-S2 |

### Separació `var/repository` vs `FILE_REPOSITORY` (xat)

| Origen | Destí MVP | Spec |
|--------|-----------|------|
| `var/avatars` (legacy) | GridFS bucket `avatars` | RF-1..3, RF-6..8 |
| `var/repository` (legacy activitat) | GridFS bucket `attachments` | RF-4, RF-5 |
| Uploads nous xat/postbox | `FILE_REPOSITORY` / `max_files` | §2 NO entra; RF-4 pas 2 fallback; acceptance §5 item regressió | OK |
| Dev sense ingest | `BLOBS_SOURCE_DIR` | §4 ordre lectura pas 3 | OK |

### No barrejar amb feature 3

| Punt | Spec feature 7 | Feature 3 (`migrate_mongo`) | Verdict |
|------|----------------|----------------------------|---------|
| GridFS ingest | Aquest spec | §11 explícit «fuera» → feature 7 | OK |
| rsync `copy-files.sh` | No eliminar fins sign-off (G-4, §2) | RF-4 rsync Fase C/D | OK |
| Estat feature 3 | §2 «continua `blocked`» | `blocked` a `feature_list.json` | OK |
| Relació temporal | GridFS **substitueix** rsync només post sign-off ops (§8) | rsync fins cutover estable | OK |
| Dades pilot local | `abacus-var` (rsync jethro ja fet) | Independent del cutover PRE/PRO | OK |

## Hallazgos

| ID | Severidad | Hallazgo | Ubicación | Recomendación |
|----|-----------|----------|-----------|---------------|
| PO-S1 | INFO | `DOMAIN.md` no documenta encara regles de blobs/avatars/GridFS ni cadena fallback | DOMAIN §4 vs spec §3–4 | Modo D: afegir RN-27..29 després de review APPROVED |
| PO-S2 | INFO | `feature_list.json` acceptance inclou «tenant pilot PRE» però spec MVP és local abacus amb PRE deferit | `feature_list.json` id 7 vs spec §2, §9 | Alinear acceptance al tancar feature o actualitzar entrada quan s'obri fase PRE (no bloqueja MVP) |
| PO-S3 | INFO | G-1 (OAuth avatar públic) obert — decisió MVP presa al spec; cal validació `guard` abans PRE | spec §9 G-1, RF-1 | Guard spec audit; no bloqueja implementació local |
| PO-S4 | INFO | Avatars conversa/context (`GET /contexts/...`, `GET /conversations/.../avatar`) deferits MVP | spec §2 NO entra, §7 mapa legacy | Acceptable; no contradicien RN-18..RN-20 (només imatge conversa) |
| PO-S5 | INFO | `POST /people/{u}/avatar` (upload) deferit — només GET al MVP | spec §2, §7 | Coherent amb abast «lectura GridFS»; upload seria feature futura |

## Preguntas al humano (si aplica)

1. **G-1 (avatar públic):** Confirmar abans PRE que mantenir `GET /people/{u}/avatar` sense OAuth és requisit de negoci (paritat legacy) i no cal restringir per instància/tenant.
2. **PO-S2:** Vols alinear ara `feature_list.json` acceptance id 7 («pilot PRE») amb «pilot local abacus» o deixar-ho per fase ops posterior?

## Cambios requeridos (si aplica)

*(Cap — spec aprovat per coherència de domini, alcance MVP i separació de features.)*
