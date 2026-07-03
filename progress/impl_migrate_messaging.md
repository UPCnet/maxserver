# Implementació — Feature 4 `migrate_messaging_plan`

- **Estat:** `done` (2026-07-03)
- **Spec:** [`specs/migrate_messaging/spec.md`](../specs/migrate_messaging/spec.md)
- **Package harness:** `infra` (codi a `max-platform/packages/max-realtime` + nginx/redis compose)
- **Dependència:** feature 5 DONE (max-api + max-auth local abacus)
- **Següent feature:** 6 `migrate_workers_plan` (després messaging local OK)

## Decisió prioritat (2026-07-03)

Opció A: completar infraestructura local abans de PRE/PRO Mongo.

## Baseline existent (Fase B skeleton)

| Component | Repo | Estat |
|-----------|------|-------|
| STOMP CONNECT + checktoken | `max-realtime/gateway.py` | Parcial — RF-1 OK stub |
| SUBSCRIBE/SEND | `max-realtime/gateway.py` | Stub ACK (no Redis) |
| Redis client + channel map | `max-realtime/redis_bus.py` | Només `chat:*:in` helper |
| OAuth checktoken | `max-realtime/auth.py` | Implementat |
| Nginx `/ws` | `max-platform/deploy/nginx/` | OK local :8880 |
| Nginx `/stomp` | — | **Pendent** (prod path RF-10) |
| Celery tasks | `max-workers/tasks/*` | Stubs — feature 6 |

## Aïllament multi-tenant (2026-07-03)

Legacy RabbitMQ mostra connexions com `abacus:ulearn.user1` — és el **login STOMP**
(`{instance}:{username}`), no el nom de l'exchange. Els exchanges wire segueixen sent
`{username}.publish/subscribe` (widget sense canvis).

Amb Redis compartit, l'aïllament és per **tenant prefix**:

| Capa | Clau / path |
|------|-------------|
| WebSocket | `/{instance}/ws` o `/stomp` |
| STOMP login | `{instance}:{username}` (validat vs path) |
| Redis inbox | `user:{tenant}:{username}:inbox` |
| Redis chat in | `chat:{tenant}:{convId}:in` |
| Mongo | `max_{instance}` |
| OAuth | `osiris_{instance}` |

`ulearn.user1` a abacus **no** rep missatges d'enginyersbcn encara que comparteixin username.

## Milestones implementació

### M1 — Gateway STOMP + Redis (feature 4 core)

| RF | Tasques | Estat |
|----|---------|-------|
| RF-1 | CONNECT checktoken + cache 60s | **DONE** |
| RF-2 | Namespace `{user}.publish/subscribe` | **DONE** |
| RF-3 | SEND → Redis `chat:{tenant}:{convId}:in` | **DONE** |
| RF-4 | Worker → notify → STOMP subscribe | **DONE** |
| RF-5 | max-api publish `activity:{tenant}:{hash}` | **DONE** (parcial gateway) |
| RF-6 | Mapatge §6 documentat al spec | OK |
| RF-7/10 | Nginx `/stomp` + `/ws` | **DONE** |
| Chat test | `config/chat-test-local.html` (2 usuaris) | **DONE** |
| Chat test grup | `config/chat-test-group.html` (Grup Alberto, 3 usuaris) | **DONE** (pàgina + test unit 3 notify) |

### M2 — REST converses widget (feature 8, pendent spec_ready)

Gestió modal grup (owner, kick, leave, delete, historial) — veure `specs/migrate_conversations_rest/spec.md`.

### M2 — Workers Celery (feature 6, després M1)

| RF | Tasques | Repo |
|----|---------|------|
| conversations | Consumer Redis `chat:*:in` → POST max-api + notify | max-workers |
| push | Consumer `push:{tenant}` → FCM stub/local | max-workers |
| syncacl | Consumer `syncacl:{tenant}` → REST ACL | max-workers |
| topology | Job `topology-reconcile` post-restore (RF-8) | max-workers o script |

### M3 — Smoke E2E local abacus

1. Widget CONNECT STOMP via nginx `:8880/abacus/ws`
2. Enviar missatge xat → Mongo `messages`
3. POST activity → event realtime subscriber
4. Contract tests messaging (nou fitxer `tests/contract/`)

### M4 — PRE (diferit, com feature 5)

Checklist `docs/migrate-messaging-dryrun-checklist.md` quan Mongo PRE estigui disponible.

## Gaps coneguts vs legacy (post-M1)

- RF-8 `topology-reconcile` — pendent (feature 4/6)
- Contract tests messaging automatitzats — pendent
- PRE smoke — diferit
- push/syncacl workers — stubs (feature 6)

## Verificació manual (2026-07-03)

- [x] Dual instància abacus + enginyersbcn — aïllament OK
- [x] Xat user1 ↔ user2 per instància
- [x] Nginx WS després de fix DNS resolve

## Comandes útils

```bash
cd max-platform
docker compose up -d --build redis max-realtime max-api max-auth
pytest packages/max-realtime/tests -v
pytest packages/max-workers/tests -v
curl http://localhost:8765/health
```

## Acceptance harness (feature 4)

- [x] RF-1..RF-4 implementats local (M1)
- [x] Nginx `/ws` + `/stomp`
- [x] Pàgina prova dual instància (abacus + enginyersbcn)
- [x] Verificació manual aïllament tenant (2026-07-03)
- [ ] Contract tests messaging E2E
- [ ] `docs/migrate-messaging-dryrun-checklist.md`
- [ ] Audits PO/Guard/A11y + reviewer ← **en curs**
- [ ] `./init.sh` verd (maxserver ratchet)
- [ ] PRE smoke — **diferit**
