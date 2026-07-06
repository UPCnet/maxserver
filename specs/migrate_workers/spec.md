# Spec — 6-migrate_workers: Workers Celery (maxbunny + maxtweety)

- **Feature id:** 6
- **Estado del spec:** draft
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Dependencia:** feature 4 (`migrate_messaging`) — Redis bus; feature 5 (`migrate_apps`) — max-api REST target

## 1. Contexto y objetivo

Avui **chandler** executa **maxbunny** + **maxtweety** (Py2.7, AMQP) via `bunny-only.cfg`. Consumeixen Rabbit i criden MAX REST amb tokens de **`config/instances.ini`**.

L'objectiu és especificar workers **Celery 5 + Redis** equivalents amb paritat funcional (conversations, push, syncacl obligatoris; maxtweety prioritat baixa).

## 2. Alcance

**Entra:**
- Mapatge plugins maxbunny → tasques Celery
- maxtweety → Celery beat/worker Twitter (prioritat baixa)
- Migració `instances.ini` + `cloudapis.ini` (Firebase)
- Contracte Redis amb feature 4 §6
- Smoke conversa + push FCM PRE (abans de PRO)

> **Entorn de proves:** tenants PRE §6.3 PROJECT.md (`abacus`, `enginyersbcn`, `miranza`, `provital`, `xaradpd`, `unite`).

**NO entra (explícito):**
- WebSocket gateway (feature 4)
- Desplegament max-api/hub (feature 5)
- Reescriptura maxcarrot wire format (preservar payloads)
- Portar Rabbit AMQP com a broker final

## 3. Legacy — maxbunny plugins

Font: `src/maxbunny/maxbunny/consumers/`, `src/maxcarrot/maxcarrot/client.py`.

| Plugin | Queue AMQP | Bindings | Acció |
|--------|------------|----------|-------|
| **conversations** | `messages` | `conversations` → `*.messages` | POST missatge MAX + publish ack |
| **push** | `push` | `*.notifications` + `activity` `#` | FCM Firebase |
| **syncacl** | `syncacl` | `syncacl` fanout | subscribe/unsubscribe/grant/revoke REST |
| **tweety** | `twitter` | `twitter` fanout | Tweet → activity MAX |

### REST endpoints cridats (per plugin)

**conversations** (`conversations.py`):
- `POST /people/{username}/conversations/{convId}/messages`
- Publish ack: exchange `{username}.publish`, rk `{convId}.notifications`

**push** (`push.py`):
- `GET /conversations/{convId}/tokens`
- `GET /contexts/{hash}/tokens`
- Firebase `firebase_admin.messaging.send()`
- Legacy iOS: `POST https://iid.googleapis.com/iid/v1:batchImport`

**syncacl** (`syncacl.py`):
- `POST /contexts/{url}/subscriptions`
- `DELETE /contexts/{url}/subscriptions/{username}`
- `PUT/DELETE /contexts/{url}/permissions/{username}/{permission}`
- `POST /people` (usuari absent)

**tweety** (plugin maxbunny, no daemon):
- `GET /contexts?twitter_enabled=True`
- `POST /contexts/{url}/activities` o `POST /people/{user}/activities`

Totes les crides usen **MaxClient** amb OAuth headers del `restricted_user` per tenant.

## 4. maxtweety (procés separat)

| Aspecte | Detall |
|---------|--------|
| Deploy | `bunny-only.cfg` supervisord `maxtweety` |
| Config | `config/maxtweety.ini` → `common.ini`, `cloudapis.ini`, `instances.ini` |
| Twitter | `[twitter]` a `cloudapis.ini` (4 claus API) |
| Stream | Tweepy → publish exchange `twitter` (fanout) |
| Restart | Queue `tweety_restart` → Redis `twitter:restart` (feature 4) |
| Hashtags | `hashtag` per secció `instances.ini` |

Pipeline: **maxtweety** (stream→bus) → **tweety plugin** (bus→MAX REST).

## 5. `config/instances.ini` — 12 tenants

Template: `config/templates/instances.ini.template`

| Clau | Rol |
|------|-----|
| `server` | URL MAX tenant |
| `restricted_user` | Compte servei (RN-14, RN-15) |
| `restricted_user_token` | JWT permanent workers |
| `language` | Locale push (`ca`/`es`/`en`) |
| `hashtag` | Twitter global (maxtweety) |

| `restricted_user` | Instancies |
|-------------------|------------|
| `restricted` | demoupcnet, unite, nanomol, abacus, generali, provital, blanquerna, enginyersbcn, evca, apdcat |
| `srv_ushare` | medichem |
| `intranet` | aspb |

**RN-14:** token `restricted_user` **no revocable** — Celery ha d'usar el mateix token post-migració o generar-ne un equivalent a max-auth.

Ubicació prod: **chandler** (manual, no buildout). Migració: un fitxer per tenant o config centralitzada env vars.

## 6. Firebase push (`cloudapis.ini`)

Codi real (`push.py`):
- `[push] firebase_file_path` — service account JSON (**obligatori**)
- `[push] firebase_push_api_key` — deprecated

Template repo **desactualitzat** (`push_certificate_file`, `android_push_api_key` legacy).

CLI legacy: `./bin/max.cloudapis -c config/common.ini -a config/cloudapis.ini`

**Smoke FCM:** requereix credencial Firebase accessible al worker staging (mateix projecte prod o staging FCM).

## 7. Mapatge Celery ← feature 4

| Legacy AMQP | Redis (feature 4) | Celery task |
|-------------|-------------------|-------------|
| `*.messages` | `chat:{tenant}:{convId}:in` | `tasks.conversations.persist_message` |
| `*.notifications` | `chat:{tenant}:{convId}:notify` | `tasks.push.notify_chat` |
| `activity` / `{hash}` | `activity:{tenant}:{hash}` | `tasks.push.notify_activity` |
| `syncacl` fanout | `syncacl:{tenant}` | `tasks.syncacl.process_acl` |
| `twitter` fanout | `twitter:{tenant}` | `tasks.tweety.ingest_tweet` |
| `tweety_restart` | `twitter:restart` | `tasks.tweety.restart_stream` |

Broker Celery: **`REDIS_URL`** (mateix Redis que gateway/API publish).

## 8. Requisitos funcionales

- **RF-1** — Tasques Celery `conversations`, `push`, `syncacl` amb paritat REST §3.
- **RF-2** — Multi-tenant: cada task resol client MAX des de config tenant (equivalent `MaxClientsWrapper`).
- **RF-3** — Reintentos: paritat maxbunny (requeue 5xx, nack cancel·lació).
- **RF-4** — Push FCM: mateixa lògica exclusió sender + `#pushdebug` (RN-8).
- **RF-5** — syncacl: paritat tasks subscribe/unsubscribe/grant/revoke (RN-10).
- **RF-6** — Migració `instances.ini`: 12 seccions amb `restricted_user` + token documentat.
- **RF-7** — Migració `cloudapis.ini` Firebase path per entorn staging/prod.
- **RF-8** — maxtweety: task/stream Twitter inclòs, prioritat baixa, activable per tenant.
- **RF-9** — Logging estructurat per tenant + task (substitueix `var/log/maxbunny.log`).
- **RF-10** — `./init.sh` ratchet verd.

## 9. Desplegament proposat

```yaml
# docker-compose fragment (esbós)
services:
  celery-worker:
    command: celery -A max_workers worker -Q conversations,push,syncacl -c 4
    environment:
      REDIS_URL: redis://redis:6379/0
      INSTANCES_CONFIG: /etc/max/instances.ini
      CLOUDAPIS_CONFIG: /etc/max/cloudapis.ini
  celery-tweety:
    command: celery -A max_workers worker -Q twitter -c 1
    profiles: ["tweety"]  # opcional staging
```

Substitueix supervisord chandler (`bunny-only.cfg`).

## 10. Plan de tests PRE (abans de PRO)

| RF | Prova |
|----|-------|
| RF-1 | Enviar missatge xat via gateway → Mongo `messages` + notificació peer |
| RF-4 | Activity comunitat subscrita → FCM a device token registrat |
| RF-5 | Publicar syncacl fanout → permisos MAX actualitzats (REST verify) |
| RF-6 | Worker tenant `medichem` usa `srv_ushare` token (només prod; a PRE usar `restricted`) |
| RF-8 | Tweet hashtag configurat → activity MAX (opcional PRE) |

### Smoke mínim (acceptance feature)

1. **Conversación:** 2 usuaris, missatge via realtime → persistit + push opcional
2. **Push FCM:** `POST /tokens` ushare → trigger activity → notificació dispositiu
3. **syncacl:** event Hub/Plone simulat → subscripció reflectida a MAX

Tenant pilot PRE: **`unite`** (alternatives: `abacus`, `enginyersbcn`). Validar els 6 tenants §6.3 abans cutover PRO.

## 11. Seqüència cutover workers

1. Mongo restore PRE (feature 3) + topology Redis (feature 4 RF-8)
2. max-api PRE operatiu (feature 5)
3. Desplegar Celery workers apuntant Redis + max-api PRE
4. Smoke §10 sobre 6 tenants PRE §6.3
5. **Aprovació PRE OK** → cutover PRO: apagar maxbunny/maxtweety chandler per tenant pilot (`unite`)
6. Escalar 12 tenants PRO; mantenir chandler com a fallback fins 7 dies OK
7. Rollback: reactivar chandler + Rabbit (feature 4 rollback nginx)

## 12. Criterios de aceptación

- [ ] `specs/migrate_workers/spec.md` complet
- [ ] Smoke conversación + push FCM en staging documentado
- [ ] Workers conversations, push, syncacl obligatorios; maxtweety incluido (prioridad baja)
- [ ] `instances.ini` restricted_user migrado por instancia (§5)
- [ ] `./init.sh` verd

## 13. Riesgos / preguntas abiertas

- [ ] **syncacl a prod chandler:** confirmar `plugins=` inclou `syncacl` (template `bunny-only` pot omitir-lo)
- [ ] **cloudapis.ini template:** actualitzar `firebase_file_path` abans migració
- [ ] **Tokens restricted:** max-auth ha d'emitir JWT no revocable per service accounts
- [ ] **Concurrència Celery:** conversations plugin legacy usa 4 workers (`conversations:4`) — replicar `-c`
- [ ] **Pub/Sub vs Streams Redis:** decisió implementació (feature 4 deixa TBD)

## 14. Referencias

- `bunny-only.cfg`, `config/templates/maxbunny.ini.template`, `maxtweety.ini.template`
- `src/maxbunny/maxbunny/consumers/*.py`, `src/maxtweety/`
- `src/maxcarrot/maxcarrot/client.py`
- `specs/migrate_messaging/spec.md` §6, §8
- `progress/explore_rabbitmq_workers.md`
- `specs/DOMAIN.md` RN-6..RN-11, RN-14
