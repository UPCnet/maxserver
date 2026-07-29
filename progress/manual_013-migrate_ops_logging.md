# manual — Feature 13 `migrate_ops_logging`

## Smoke local (Docker)

```bash
cd max-platform
docker compose up -d
./scripts/smoke-logging.sh
```

Esperado: `OK: nginx + max-api JSON logs contain request_id …`

## Kibana (PRE/PRO)

```
request_id:"<uuid-copiado-del-error>"
```

Comprobar cadena: nginx → max-api → max-workers (`log_channel`).

## Hub Exceptions

1. Provocar 500 en max-api o hub-api.
2. Hub admin → Exceptions: documento en Mongo (`hub.exceptions` o `max_{tenant}.exceptions`).
3. Comprobar campos `request_id`, `traceback`, `raw_request` vía API o Compass.

## hub-admin

DevTools → Network: todas las peticiones HTTP llevan `X-Request-ID`.
