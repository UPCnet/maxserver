# Spec — 3-migrate_mongo: Migración MongoDB sin pérdida de datos

- **Feature id:** 3
- **Estado del spec:** spec_ready *(aprobado 2026-06-29)*
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)

## 1. Contexto y objetivo

La renovación del stack MAX (FastAPI, WebSocket, Celery) **preserva MongoDB** como fuente de verdad: 12 tenants de producción → **24 bases de datos** (`max_*` + `osiris_*`) más ficheros `var/avatars` y `var/repository` por instancia en everdell.

Este spec define un procedimiento **verificable** de backup, restore en PRE (validación pre-PRO) y checklist de cutover/rollback, alineado con `specs/PROJECT.md` §6.1, §6.3 y §7.

> **Entorn de proves:** restore i dry-run a PRE abans de PRO. Tenants PRE disponibles: `abacus`, `enginyersbcn`, `miranza`, `provital`, `xaradpd`, `unite` — veure PROJECT.md §6.3.

## 2. Alcance

**Entra:**
- Inventario y procedimiento `mongodump`/`mongorestore` de las 24 DBs
- Auth MongoDB (`mongoauth.cfg`), índices (`config/mongodb.indexes`, `bin/max.mongoindexes`)
- Migración filesystem: `var/avatars`, `var/repository` por buildout de instancia
- **Plan de actualización MongoDB 5.0.32 → 8.x** (§10) — última estable ([MongoDB release notes](https://www.mongodb.com/es/docs/manual/release-notes/))
- Dry-run en PRE con **MongoDB 8.x** (cluster nuevo; hoy `mongodbmaxpre.upc.edu` en 5.0.32)
- **GridFS blobs:** explícitamente **fuera** de este spec — feature 7 `migrate_blobs_gridfs` (§11); rsync `var/` se mantiene en Fase C/D
- Plan rollback (mongodump pre-cutover)
- Checklist operativo en `scripts/migrate-mongo/` (nuevo)

**NO entra (explícito):**
- Migración Hub `/info` (feature 5)
- Workers Rabbit/Celery (features 4, 6)
- Cambio de `osiris.jwt.secret` (decisión operativa aparte; ver RF-8)
- MongoDB cluster 3 nodos buildout legacy (`mongodb-only.cfg`) — prod usa Docker 5.0.32 externo
- Datos de dominios obsoletos Hub (`upc-test`, `upc`, `upcnet`, `ithinkupc`)
- Consolidación avatars/repository en GridFS — ver feature 7 §11 (post-cutover)

## 3. Inventario producción (§6.1)

| Instancia | DB MAX | DB Osiris | `restricted_user` (chandler) |
|-----------|--------|-----------|------------------------------|
| demoupcnet | max_demoupcnet | osiris_demoupcnet | restricted |
| unite | max_unite | osiris_unite | restricted |
| medichem | max_medichem | osiris_medichem | srv_ushare |
| nanomol | max_nanomol | osiris_nanomol | restricted |
| abacus | max_abacus | osiris_abacus | restricted |
| generali | max_generali | osiris_generali | restricted |
| provital | max_provital | osiris_provital | restricted |
| blanquerna | max_blanquerna | osiris_blanquerna | restricted |
| aspb | max_aspb | osiris_aspb | intranet |
| enginyersbcn | max_enginyersbcn | osiris_enginyersbcn | restricted |
| evca | max_evca | osiris_evca | restricted |
| apdcat | max_apdcat | osiris_apdcat | restricted |

**Total:** 12 instancias → 24 DBs + 12×(`var/avatars` + `var/repository`).

### Topología datos

```
everdell (12 buildouts MAX+Osiris)          chandler (workers)
├── max_<instance>/var/avatars              └── config/instances.ini
├── max_<instance>/var/repository               (no avatars/repo local)
└── config/max.ini, osiris.ini
         │
         ▼
MongoDB 5.0.32 Docker (mongodbmax) — 24 DBs compartidas
         │
         │  §10 upgrade + migración
         ▼
MongoDB 8.x Docker (cluster renovación) — 24 DBs + stack FastAPI
```

## 4. Requisitos funcionales

- **RF-1** — Script/checklist documenta `mongodump` autenticado por cada par `max_*` + `osiris_*` desde el host Mongo prod.
- **RF-2** — Restore en staging verifica conteo de documentos por colección crítica (`users`, `activity`, `contexts`, `conversations`, `messages`, tokens Osiris).
- **RF-3** — Post-restore: `./bin/max.mongoindexes` aplica índices de `config/mongodb.indexes` (31 definiciones).
- **RF-4** — Post-restore: copia `var/avatars` y `var/repository` al buildout staging correspondiente; smoke avatar HTTP + descarga de fichero actividad.
- **RF-5** — Auth: `mongoauth.cfg` con `[mongo-auth] enabled/authdb/username/password` coherente en MAX, Osiris y `config/common.ini` (workers).
- **RF-6** — Dry-run staging: OAuth token válido + lectura timeline + conversación existente sin error 5xx.
- **RF-7** — Rollback: mongodump completo pre-cutover almacenado ≥7 días; procedimiento restore inverso documentado.
- **RF-8** — JWT: documentar si se preserva `osiris.jwt.secret` por instancia (re-login masivo si cambia — RN-13..17).
- **RF-9** — Plan de upgrade documenta versión origen (5.0.32), destino (8.x último patch) y camino obligatorio 5.0 → 6.0 → 7.0 → 8.0 (no salto directo in-place).
- **RF-10** — PRE: restore sobre cluster Mongo **8.x**; smoke legacy (Py2.7) + stack moderno (`max-platform`) contra mismas DBs.
- **RF-11** — Post-restore en 8.x: `setFeatureCompatibilityVersion: "8.0"` solo tras smoke OK; script `upgrade-check.sh` valida versión binaria + FCV + conectividad drivers.
- **RF-12** — Matriz drivers: legacy `pymongo 3.12.3` (solo durante convivencia); stack nuevo **PyMongo ≥ 4.10** (requerido para Mongo 8).

## 5. Diseño propuesto

- **Paquete / capa:** `infra`
- **Archivos a crear:**
  - `scripts/migrate-mongo/dump-all.sh` — dump per carpetes o `--archive` (format infra)
  - `scripts/migrate-mongo/restore-archive.sh` — restore arxiu únic PRE/PRO
  - `scripts/migrate-mongo/list-archive.sh` — inspecció arxiu
  - `scripts/migrate-mongo/restore-staging.sh` — restore per carpetes (legacy)
  - `scripts/migrate-mongo/copy-files.sh` — rsync avatars/repository
  - `scripts/migrate-mongo/verify-counts.py` — conteos pre/post
  - `scripts/migrate-mongo/upgrade-check.sh` — versión servidor, FCV, ping auth
  - `scripts/migrate-mongo/local-pilot.sh` — pilot local amb `--archive`
  - `scripts/migrate-mongo/README.md` — runbook operativo
  - `docs/migrate-mongo-dryrun-checklist.md` — checklist humano staging
  - `docs/migrate-mongo-upgrade-plan.md` — plan detallado §10 (ops)
  - `docs/migrate-mongo-local-pilot.md` — pilot local arxiu PRE

### Format backup infra (PRE i PRO)

Un sol fitxer per cluster (`mongodump --archive`):

| Entorn | Fitxer | Contingut |
|--------|--------|-----------|
| PRE | `mongodbmax-pre-YYYYMMDD` | Totes DBs PRE |
| PRO | `mongodbmax-pro-YYYYMMDD` | 24 DBs (12 tenants) |

Restore filtrat per tenant:

```bash
./scripts/migrate-mongo/restore-archive.sh \
  --archive /path/mongodbmax-pre-20260629 \
  --instance abacus --docker

# 6 tenants PRE
./scripts/migrate-mongo/restore-archive.sh --archive ... --pre --docker

# 12 tenants PRO
./scripts/migrate-mongo/restore-archive.sh --archive ... --all --docker
```

### Procedimiento dump (prod)

```bash
# Variables ops (no commitear secrets)
MONGO_HOST=mongodbmax.upc.edu
MONGO_USER=admin
MONGO_AUTHDB=admin
BACKUP_ROOT=/backup/max-migration/$(date +%Y%m%d)

for INSTANCE in demoupcnet unite medichem nanomol abacus generali \
                provital blanquerna aspb enginyersbcn evca apdcat; do
  for DB in max_${INSTANCE} osiris_${INSTANCE}; do
    ./bin/mongodump \
      --host "${MONGO_HOST}" \
      --username "${MONGO_USER}" --password "${MONGO_PASS}" \
      --authenticationDatabase "${MONGO_AUTHDB}" \
      --db "${DB}" -v --out "${BACKUP_ROOT}/${DB}"
  done
done
```

Referencia legacy: [`docs/mongodb.rst`](../../docs/mongodb.rst).

### Procedimiento restore (staging / cluster Mongo 8.x)

```bash
# Cluster destino: MongoDB 8.x (docker image mongo:8.x o despliegue ops)
STAGING_HOST=staging-mongo.internal   # ej. mongodbmaxpre.upc.edu tras upgrade
for DB in max_demoupcnet osiris_demoupcnet ...; do
  ./bin/mongorestore \
    --host "${STAGING_HOST}" \
    --username admin --password "${STAGING_PASS}" \
    --authenticationDatabase admin \
    --drop \
    "${BACKUP_ROOT}/${DB}"
done

# Tras restore completo y smoke OK:
mongosh --host "${STAGING_HOST}" -u admin -p "${STAGING_PASS}" --authenticationDatabase admin \
  --eval 'db.adminCommand({ setFeatureCompatibilityVersion: "8.0", confirm: true })'
./scripts/migrate-mongo/upgrade-check.sh "${STAGING_HOST}"

# Desde buildout everdell de una instancia piloto (demoupcnet):
./bin/max.mongoindexes -c config/max.ini
./bin/max.rabbit   # després de validar Mongo (feature 4)
```

### Ficheros filesystem

Por instancia everdell (`/var/{server_dns}/{instance_name}/`):

| Origen | Destino staging | Config key |
|--------|-----------------|------------|
| `var/avatars/` | mismo path relativo | `avatar_folder` en `config/max.ini` |
| `var/repository/` | mismo path relativo | `file_repository` en `config/max.ini` |

```bash
rsync -avz everdell:/var/maxserver/demoupcnet/var/avatars/ \
  staging:/var/maxserver/demoupcnet/var/avatars/
rsync -avz everdell:/var/maxserver/demoupcnet/var/repository/ \
  staging:/var/maxserver/demoupcnet/var/repository/
```

### Config keys cutover

| Área | Archivo / clave |
|------|-----------------|
| URL Mongo | `[urls] mongo`, `[hosts] mongodb`, `[ports] mongodb` |
| Auth | `mongoauth.cfg` → `mongodb.auth*`, `osiris.mongodb.auth*` |
| Cluster | `[mongodb-config] cluster_enabled`, `cluster_hosts`, `replica_set` |
| Nombre DB | `[max-config] name`, `[osiris-config] name` |
| JWT | `[osiris-config] secret`, `expiry`, `algorithm` |

## 6. Criterios de aceptación

- [ ] `specs/migrate_mongo/spec.md` con procedimiento verificable (este documento + scripts)
- [ ] Scripts `scripts/migrate-mongo/*` ejecutables en entorno con `bin/mongodump` (buildout o MongoDB tools 5.x)
- [ ] Checklist dry-run staging en `docs/migrate-mongo-dryrun-checklist.md`
- [ ] Lista 12 instancias → 24 DBs confirmada (§3 = `specs/PROJECT.md` §6.1)
- [ ] Dry-run documentado: restore `unite` (o `abacus`) en PRE **Mongo 8.x** + smoke OAuth + timeline + avatar estático
- [ ] `docs/migrate-mongo-upgrade-plan.md` con camino 5.0 → 8.0 y estrategia elegida (§10.2)
- [ ] `upgrade-check.sh` confirma servidor 8.x + FCV `8.0` en PRE tras smoke
- [ ] `./init.sh` verde (ratchet)

## 7. Plan de tests

| RF | Verificación |
|----|--------------|
| RF-1 | Ejecutar `dump-all.sh --dry-run` (lista DBs sin dump real) |
| RF-2 | `verify-counts.py` pre/post restore — diferencia 0 en colecciones críticas |
| RF-3 | `db.users.getIndexes()` incluye `username_1` tras `max.mongoindexes` |
| RF-4 | GET `/people/{user}/avatar` 200; GET actividad imagen `/activities/{id}/image/thumb` 200 |
| RF-6 | Smoke script curl OAuth + GET `/people/{user}/activities` |
| RF-7 | Simulacro rollback restore en staging secundario |
| RF-9..12 | `upgrade-check.sh` + restore 8.x PRE + contract tests `max-platform` contra datos reales |
| RF-10 | Smoke dual: buildout legacy apuntando a Mongo 8 PRE + `docker compose` max-platform |

## 8. Riesgos / preguntas abiertas

- [ ] **Buildout Mongo 2.6.10 vs prod 5.0.32:** usar `mongodump`/`mongorestore` del cliente **8.x** (MongoDB Database Tools) apuntando al cluster prod para dump y al cluster 8.x para restore.
- [ ] **Salto de versión:** MongoDB no permite 5.0 → 8.0 in-place; ver §10 (greenfield restore vs rolling upgrade 5→6→7→8).
- [ ] **pymongo legacy 3.12.3 vs Mongo 8:** validar lectura/escritura en PRE antes de cutover; stack moderno PyMongo ≥ 4.10.
- [ ] **FCV rollback:** tras `setFeatureCompatibilityVersion: "8.0"`, downgrade binario requiere bajar FCV primero — preferir rollback vía mongodump pre-FCV.
- [ ] **Credenciales prod:** no están en repo; ops debe proveer `MONGO_PASS` y host real (`mongodbmax.upc.edu` documentado, no wired en buildout).
- [ ] **`maxscripts` externo:** verificar `bin/max.mongoindexes --help` en everdell post-buildout.
- [ ] **Tamaño backup:** estimar espacio disco antes de cutover (12 tenants prod).
- [ ] **ObjectIds y embeds:** restore preserva IDs — requisito para tokens OAuth y referencias actividad (RN-1..RN-17).
- [ ] **Ventana cutover:** coordinar parada escritura breve o read-only durante dump final.

## 9. Checklist dry-run PRE (resumen — abans de PRO)

1. [ ] Provisionar cluster Mongo **8.x** PRE + auth (`mongoauth.cfg` PRE; host PRE post-upgrade)
2. [ ] Dump piloto `max_unite` + `osiris_unite` (o `abacus`) desde prod 5.0.32
3. [ ] Restore con `--drop` en PRE Mongo 8.x (`mongorestore` Database Tools actuales)
4. [ ] `max.mongoindexes` + rsync avatars/repository tenant pilot
5. [ ] Bootstrap buildout PRE + `max-platform` apuntando a Mongo PRE 8.x
6. [ ] Smoke: OAuth token → GET activities → GET avatar → login widget + contract tests platform
7. [ ] `upgrade-check.sh` + FCV `8.0` solo si smoke OK
8. [ ] Documentar tiempos y tamaños en `docs/migrate-mongo-dryrun-checklist.md`
9. [ ] Escalar restore a 6 tenants PRE §6.3; aprobación ops antes de cutover PRO (12 instancias)

## 10. Plan de actualización MongoDB (5.0.32 → 8.x)

### 10.1 Estado actual vs objetivo

| Componente | Hoy (PRO) | Objetivo renovación |
|------------|-----------|---------------------|
| Servidor MongoDB | Docker **5.0.32** (`mongodbmax.upc.edu`) | Docker **8.x** (último patch estable serie 8 — [release notes](https://www.mongodb.com/es/docs/manual/release-notes/)) |
| PRE | `mongodbmaxpre.upc.edu` 5.0.32 | Cluster **8.x** (nuevo o upgrade) |
| Stack moderno | ~~`mongo:7`~~ → **`mongo:8.0.9`** (U0 fet) | `mongo:8.x` patch fijado en PRO/PRE deploy |
| Driver legacy (Py2.7) | pymongo **3.12.3** | Convivencia temporal en PRE; retirada post-cutover |
| Driver moderno (Py3.12) | — | PyMongo **≥ 4.10** (Motor si async en max-api) |
| Buildout `mongodb-only.cfg` | Mongo **2.6.10** (cluster 3 nodos legacy, no prod) | **No migrar** — prod usa Docker externo |

> **¿Por qué 8 y no 7?** MongoDB 8.x es la [versión estable actual](https://www.mongodb.com/es/docs/manual/release-notes/) (serie 8.3). El spec inicial apuntaba a 7 solo porque `max-platform/docker-compose.yml` ya tenía `mongo:7` — conservador, no técnico. Con estrategia A (greenfield restore), `mongodump` 5.0 → `mongorestore` 8.x es válido; el salto de major lo absorbe el cluster nuevo, no el prod in-place. Acción previa: actualizar `max-platform` a `mongo:8.x` y validar PyMongo en CI antes del dry-run PRE.

### 10.2 Estrategias (elegir una con ops)

| Estrategia | Descripción | Cuándo usar |
|------------|-------------|-------------|
| **A — Greenfield restore** *(recomendada)* | `mongodump` desde 5.0.32 → `mongorestore` en cluster **nuevo** Mongo 8.x (PRE, luego PRO). Sin upgrade in-place del cluster actual. | Renovación completa del stack; ventana cutover planificada |
| **B — Rolling upgrade in-place** | Sobre replica set existente: 5.0 → 6.0 → 7.0 → 8.0 (FCV por major), secondaries primero. | Mantener mismo hardware/host; replica set ya operativo |

**Recomendación:** estrategia **A** para MAX — el cutover de datos ya implica dump/restore (§5); el cluster PRO 5.0.32 queda como fallback hasta validar PRO en 8.x.

### 10.3 Camino de versión obligatorio (estrategia B)

MongoDB **no permite** saltar majors. Secuencia documentada:

```
5.0.32 ──► 6.0.x ──► 7.0.x ──► 8.0.x (latest patch cada major)
           FCV 6.0    FCV 7.0    FCV 8.0
```

Por cada salto:
1. Backup completo (`mongodump` o snapshot volumen Docker)
2. Actualizar imagen/binario a último **patch** de la major destino
3. Rolling upgrade: secondaries → step down primary → upgrade primary
4. Verificar `db.version()` en todos los nodos
5. `db.adminCommand({ setFeatureCompatibilityVersion: "<major>", confirm: true })`
6. Smoke apps antes del siguiente salto

Referencia: [MongoDB release notes](https://www.mongodb.com/es/docs/manual/release-notes/) · [upgrade replica set](https://www.mongodb.com/docs/manual/release-notes/7.0-upgrade-replica-set/) (patrón rolling; repetir per major fins 8.0).

### 10.4 Fases operativas (estrategia A — recomendada)

| Fase | Entorno | Acción | Gate |
|------|---------|--------|------|
| **U0** | Dev local | `max-platform` con `mongo:8.x`; contract tests contra mongo vacío | CI verde |
| **U1** | PRE | Desplegar cluster Mongo 8.x; replicar usuarios auth desde prod (`mongoauth.cfg`) | `upgrade-check.sh` ping OK |
| **U2** | PRE | Dump 1 tenant piloto desde prod 5.0.32 → restore 8.x | `verify-counts.py` diff 0 |
| **U3** | PRE | Smoke legacy buildout + max-platform contra Mongo 8 PRE | OAuth + activities + contract tests |
| **U4** | PRE | Restore 6 tenants §6.3; FCV `8.0` | Checklist §9 completo |
| **U5** | PRO | `mongodump` final prod 5.0.32 (read-only breve) | Backup ≥7 días |
| **U6** | PRO | Restore 24 DBs en cluster PRO Mongo 8.x; cutover DNS/apps | Smoke PRO 12 instancias |
| **U7** | PRO | FCV `8.0`; apagar cluster 5.0.32 tras periodo observación | Ops sign-off |

### 10.5 Herramientas y compatibilidad

| Herramienta | Versión mínima | Uso |
|-------------|----------------|-----|
| MongoDB Database Tools | **100.x** (pareja 8.x) | `mongodump` / `mongorestore` cross-version |
| `mongosh` | 2.x | FCV, diagnóstico, índices |
| PyMongo (max-api, max-auth, …) | **≥ 4.10** | Stack moderno + MongoDB 8 |
| PyMongo (legacy max/osiris) | 3.12.3 | Solo validación PRE; no target final |

**Regla:** dump desde 5.0 con Database Tools actuales es soportado; restore a 8.x preserva ObjectIds y embeds (RN-1..17).

### 10.6 Validación post-upgrade

```bash
# Versión servidor
mongosh --host "${HOST}" --eval 'db.version()'

# FCV
mongosh --host "${HOST}" --eval \
  'db.adminCommand({ getParameter: 1, featureCompatibilityVersion: 1 })'

# Índices críticos (por DB piloto)
mongosh --host "${HOST}" max_unite --eval 'db.users.getIndexes()'

# Smoke aplicación
./scripts/migrate-mongo/upgrade-check.sh "${HOST}"
# + smoke OAuth + contract tests max-platform (Fase C)
```

### 10.7 Rollback upgrade

| Momento | Acción |
|---------|--------|
| Antes de FCV 8.0 | Restaurar cluster 5.0.32 desde mongodump pre-cutover; revertir DNS |
| Tras FCV 8.0 | Rollback binario requiere bajar FCV — **preferir restore desde backup** |
| Stack moderno | Revertir `MONGO_URL` al cluster 5.0.32 legacy (solo emergencia) |

### 10.8 Entregables upgrade (infra)

- [ ] `docs/migrate-mongo-upgrade-plan.md` — runbook ops con estrategia A/B acordada
- [ ] `scripts/migrate-mongo/upgrade-check.sh` — automatiza §10.6
- [ ] Pin explícito imagen Docker PRO/PRE: `mongo:8.x.y` (patch fijado en deploy, no tag flotante)
- [ ] Bump `max-platform/docker-compose.yml`: `mongo:7` → `mongo:8.x.y` (prerequisito U0)
- [ ] Ticket ops: ventana U5–U6 + espacio disco backup (12 tenants × 2 DBs)

## 11. GridFS — diferido (feature 7)

**Decisión:** no barrejar migración Mongo (Fase C/D) con consolidación de blobs. `var/avatars` + `var/repository` siguen en filesystem con **rsync** (RF-4) hasta cutover estable.

**Feature backlog:** `migrate_blobs_gridfs` (id 7, `feature_list.json`, `pending`).

| Fase | Acción |
|------|--------|
| Ara (feature 3) | rsync + smoke avatar/adjunt des de disc |
| Post-cutover PRO | Architect spec feature 7: GridFS buckets `avatars` + `attachments` |
| Implementació | `ingest-blobs-to-gridfs.py` + max-api GET des de GridFS |
| Sign-off | Eliminar rsync de `copy-files.sh` |

**Prova de concepte GridFS** (només PRE, després de U4): script dry-run sobre tenant pilot — comptar fitxers disc vs referències Mongo a `activity.object`; no alterar prod.
