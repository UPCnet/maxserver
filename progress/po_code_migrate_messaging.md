# Product Owner (code) — feature 4 `migrate_messaging_plan`

**Veredicto:** APPROVED

## Resumen

El flux M1 local (STOMP CONNECT → xat → persistència REST → notify inbox) és coherent amb RN-6, RN-7 i RN-13, amb aïllament multi-tenant verificat manualment (abacus + enginyersbcn). RN-11 queda **parcialment** implementat (publicació per context OK; filtrat per subscripció de context pendent RF-8), d’acord amb l’abast M1 declarat a `impl_migrate_messaging.md`.

## Cobertura RN / RF

| RN o RF | Implementación | Estado |
|---------|----------------|--------|
| RN-6 (login STOMP `{tenant}:{user}` + checktoken) | `max_realtime/auth.py` `parse_login()` + `checktoken()`; `gateway.py` CONNECT | OK |
| RN-6 (exchanges Rabbit `{user}.publish/subscribe`) | Substituït per namespaces STOMP + Redis dinàmic (no provisioning Rabbit) | OK (N/A stack nou) |
| RN-7 (xat STOMP → worker → POST REST) | `gateway.py` SEND → `chat:{tenant}:{convId}:in` → `conversations.persist_message` → `POST .../messages` | OK |
| RN-11 (publish activity per context) | `max_api/redis_events.py` `publish_activity_event()` → `activity:{tenant}:{hash}` | OK |
| RN-11 (delivery només subscriptors context) | `gateway.py` `_listen_activity_feed()` psub `activity:{tenant}:*` sense filtre `subscribedTo` | **PENDENT** (RF-8) |
| RN-13 (cache checktoken 60s, paritat revocació) | `auth.py` `_token_cache` + `oauth_cache_ttl_seconds=60` | OK |
| RF-1 | CONNECT + rebutjar token invàlid | OK |
| RF-2 | `namespaces.py` `assert_user_namespace()` | OK |
| RF-3 / RF-4 | Redis in + worker notify `user:{tenant}:{user}:inbox` | OK |
| RF-5 | Publicació API OK; gateway sense filtre subscripció | PARCIAL |
| RF-7 / RF-10 | nginx `/ws` + `/stomp` → `max-realtime` | OK |
| RF-8 | `topology-reconcile` | **PENDENT** (fora M1) |
| Aïllament tenant Redis inbox | `user:{tenant}:{username}:inbox` (realtime + workers); test + manual dual tenant | OK |

## Traçabilitat domini — detall

### RN-6 — Login STOMP

- `parse_login("abacus:ulearn.user1", "abacus")` extreu username i rebutja `domain mismatch` si el prefix no coincideix amb el path WebSocket (`/{instance}/ws|stomp`).
- CONNECT crida `checktoken(instance, username, passcode)` abans d’acceptar sessió.
- Paritat legacy: login `{domain}:{username}` o `{username}` documentada al spec §3.

### RN-7 — Xat

```
STOMP SEND → publish_chat_in(chat:{tenant}:{convId}:in)
  → max-workers persist_message → POST max-api /people/{sender}/conversations/{id}/messages
  → publish_user_inbox(user:{tenant}:{participant}:inbox)
  → gateway _listen_user_inbox → STOMP MESSAGE
```

- Worker usa `restricted_user` + service token (paritat maxbunny).
- Payload MaxCarrot ack (`pack_message_ack`: `a:k`, `o:m`).

### RN-11 — Activity realtime (parcial)

- `POST /activities` publica a `activity:{tenant}:{context_hash}` amb `routing_key` `{hash}.activity` — alineat amb mapatge spec §6.
- El gateway reenvia **tot** el patró `activity:{tenant}:*` a qualsevol client SUBSCRIBE; legacy limita via `max.rabbit` / `bind_user_to_context` només contexts de `users.subscribedTo[]`.
- **No bloqueja M1 xat**; cal RF-8/`topology-reconcile` abans PRE/cutover per tancar RN-11.

### RN-13 — Cache token

- Cache en memòria per clau `{instance}:{token}:{username}:{scope}`; TTL 60s (`OAUTH_CACHE_TTL_SECONDS`).
- Cacheja tant tokens vàlids com invàlids dins la finestra (paritat finestra revocació RN-2/RN-13).

### Aïllament multi-tenant — `user:{tenant}:{user}:inbox`

| Capa | Mecanisme | Evidència |
|------|-----------|-----------|
| WebSocket | Path `/{instance}/ws\|stomp` fixa tenant sessió | `main.py`, nginx `max-api.conf` |
| STOMP login | `parse_login` rebutja tenant al login ≠ path | `test_auth_login.py` |
| Redis chat in | `chat:{tenant}:{convId}:in` | `redis_bus.py`, `test_tenant_isolation.py` |
| Redis inbox | `user:{tenant}:{username}:inbox` | `redis_bus.py`, `max_workers/notify.py` |
| Worker | Descarta payload si `payload.tenant != channel.tenant` | `conversations.py` L101-103 |
| Manual | Dual abacus + enginyersbcn sense creuament (2026-07-03) | `manual_migrate_messaging.md` |

## Hallazgos

| ID | Severidad | Hallazgo | Archivo | Recomendación |
|----|-----------|----------|---------|---------------|
| PO-C1 | MEDIUM | RN-11: tot subscriber connectat rep activity de qualsevol context del tenant, no només `subscribedTo[]` | `max_realtime/gateway.py` `_listen_activity_feed()` | RF-8: inbox per context o filtre gateway/worker abans PRE |
| PO-C2 | LOW | RN-11 no verificat manualment (només xat dual tenant) | — | Afegir prova M3 §3 abans tancar feature |
| PO-C3 | INFO | RF-8 `topology-reconcile` absent | max-workers | Feature 4/6 — ja documentat impl |
| PO-C4 | INFO | Contract tests messaging E2E automatitzats pendents | `tests/contract/` | No bloqueja domini M1; requerit per harness close |

## Cambios requeridos (si aplica)

*(Cap per M1 — gaps PO-C1..C4 registrats per RF-8, M3 i tancament harness.)*

## Notes PO

- El provisioning Rabbit `{username}.publish/subscribe` (RN-6 legacy) no aplica al bus Redis; equivalència funcional via namespaces STOMP + channels tenant-prefixed.
- PRE smoke i RF-8 explícitament fora abast M1 (decisió humana 2026-07-03).
