# Manual — feature 3 `migrate_mongo_plan`

## U0 local (sense PRE) — 2026-06-29 ✓

1. `cd max-platform && docker compose up -d mongo` (imatge `mongo:8.0.9`)
2. `cd maxserver && ./scripts/migrate-mongo/local-u0-smoke.sh`
3. `cd max-platform && pytest tests/contract/v3 -m "not golden"`

**Resultat:** OK — stack modern compatible Mongo 8 local.

## Pilot local abacus — 2026-06-29 ✓

1. Arxiu rebut: `~/Downloads/mongodbmax-pre-20260629`
2. Restore:
   ```bash
   cd maxserver
   ./scripts/migrate-mongo/local-pilot.sh \
     --archive ~/Downloads/mongodbmax-pre-20260629 \
     --instance abacus
   ```
3. Comptes esperats: users 1056, activity 26391, contexts 13, tokens 1604
4. Inspecció manual: `docs/migrate-mongo-consultas.pdf`

**Resultat:** OK — dades PRE abacus restaurades a Mongo 8.0.9 local.

## U3 local — smoke dades reals (següent pas)

### Opció A — Legacy buildout (recomanada fins que max-api llegeixi Mongo)

1. Configurar `mongoauth.cfg` / `max.ini` per apuntar a `127.0.0.1:27018` tenant abacus
2. `./bin/max.mongoindexes -c config/max.ini` (índexs)
3. Smoke:
   - OAuth token (Osiris) usuari de prova
   - GET `/people/{user}/activities`
   - GET avatar estàtic
4. Si tot OK:
   ```bash
   docker exec max-platform-mongo-1 mongosh admin --eval \
     'db.adminCommand({setFeatureCompatibilityVersion:"8.0",confirm:true})'
   REQUIRE_FCV=1 ./scripts/migrate-mongo/upgrade-check.sh 127.0.0.1
   ```

### Opció B — Stack modern (max-api lectura Mongo)

1. `.env`: `DEFAULT_INSTANCE=abacus`
2. Implementar endpoints max-api contra `max_abacus` (feature 5)
3. `docker compose up --build`
4. Contract tests ampliats tenant abacus

## Quan tinguis PRE Mongo 8.x

Seguir `docs/migrate-mongo-dryrun-checklist.md`:

1. Export credencials: `MONGO_HOST`, `MONGO_PASS`, `STAGING_HOST`
2. `./scripts/migrate-mongo/restore-archive.sh --archive ... --pre --docker`
3. `./scripts/migrate-mongo/copy-files.sh --instance abacus`
4. Smoke OAuth + avatar per tenant
5. `REQUIRE_FCV=1 ./scripts/migrate-mongo/upgrade-check.sh $STAGING_HOST`

## Rollback

Mantenir backup prod; restore invers abans de FCV 8.0 — veure `docs/migrate-mongo-upgrade-plan.md`.

Local: `cd max-platform && docker compose down -v`
