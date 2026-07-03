# Manual — Feature 4 messaging (local abacus + enginyersbcn)

## Requisits

```bash
cd max-platform
docker compose up -d --build
# Després de rebuild: docker compose restart nginx  (o DNS resolve ja configurat)
```

## Mongo — dues instàncies

```bash
# Des de maxserver
./scripts/migrate-mongo/restore-archive.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 --instance abacus --docker
./scripts/migrate-mongo/restore-archive.sh \
  --archive ~/Downloads/mongodbmax-pre-20260629 --instance enginyersbcn --docker
```

## Prova grup (3+ participants) — Grup Alberto

Conversa Mongo abacus: `6555ec4e1453f973b02e28af` (ulearn.user1, user3, user4).

1. `cd max-platform/config && python3 -m http.server 9000`
2. Obrir http://localhost:9000/chat-test-group.html
3. Connectar els 3 panells (password LDAP UPC)
4. Enviar des de user1 → user3 i user4 han de rebre STOMP MESSAGE
5. Enviar des de user3 → user1 i user4 repen
6. **PASS (2026-07-03):** user1 ↔ user3 bidireccional («Hola», «Que tal?», «Bien»); notify als 3 participants OK

Script automatitzat (xarxa Docker, token-bypass):

```bash
cd max-platform
docker compose exec -T \
  -e USE_TOKEN_BYPASS=1 \
  -e MAX_AUTH_URL=http://max-auth:8080/abacus \
  -e MAX_WS_URL=ws://max-realtime:8765/abacus/ws \
  max-workers python - < scripts/smoke-group-chat.py
```

**Nota:** la gestió de grup (modal widget: afegir, expulsar, owner, esborrar) requereix **feature 8** REST parity — fora scope feature 4.

## Prova dual instància (aïllament tenant)

1. `cd max-platform/config && python3 -m http.server 9000`
2. Obrir http://localhost:9000/chat-test-dual-instance.html
3. Connectar STOMP als 4 panells (LDAP UPC)
4. Enviar «Hola Abacus» des d'abacus/user1 → només abacus/user2 rep
5. Enviar des d'enginyersbcn/user1 → només enginyersbcn/user2 rep
6. **PASS (2026-07-03):** cap creuament abacus ↔ enginyersbcn amb mateix username

## Prova xat 2 usuaris (una instància)

http://localhost:9000/chat-test-local.html — abacus per defecte.

## Checks ràpids

| Prova | Comanda |
|-------|---------|
| Health realtime | `curl http://localhost:8765/health` |
| Health nginx | `curl http://localhost:8880/health` |
| WS via nginx | `ws://localhost:8880/abacus/ws` |

## Flux implementat (M1)

```
STOMP SEND → max-realtime → Redis chat:{tenant}:{convId}:in
  → max-workers → POST max-api → Redis user:{tenant}:{user}:inbox
  → max-realtime → STOMP MESSAGE
```

## Accesibilitat (pàgines prova dev)

1. **Tab:** recorre camps → Connectar STOMP → Enviar sense ratlla (local i dual).
2. **Focus visible:** outline als botons i camps (`:focus-visible`).
3. **Dual instància:** cada panell té `aria-label` únic (instància + usuari) als controls i al log.
4. **Errors connexió:** status amb `role="alert"` + `aria-live="assertive"`.
5. **Log:** `role="log"`, `aria-relevant="additions"`, `tabindex="0"` per desplaçar amb teclat.

## Pendent (fora MVP local)

- RF-8 topology-reconcile (+ activity realtime RF-5 per context)
- Contract tests messaging E2E automatitzats
- PRE smoke — diferit
