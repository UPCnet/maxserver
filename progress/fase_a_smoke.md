# Fase A — smoke local (2026-06-26)

Stack: `max-platform` @ `~/Development/Plone/max-platform`  
Model: clones buildout-style a `packages/` (no submodules)

## Prerequisits

```bash
./scripts/clone-all.sh
./scripts/setup-venv.sh
cp .env.example .env    # MONGO_HOST_PORT=27018 (evita maxserver-test-mongo)
docker compose up --build
```

## Smoke manual

| Check | Comanda | Resultat esperat |
|-------|---------|------------------|
| max-api health | `curl -s http://localhost:8000/health` | `{"status":"ok","service":"max-api"}` |
| max-api info | `curl -s http://localhost:8000/demoupcnet/info` | JSON amb `max.oauth_server` |
| max-auth health | `curl -s http://localhost:8080/health` | `{"status":"ok","service":"max-auth"}` |
| OAuth flow | POST `/demoupcnet/token` + GET `/checktoken` | token + username |
| Unit tests | `pytest packages/max-api/tests packages/max-auth/tests -q` | 5 passed |
| Contract tests | `pytest tests/contract/v3 -m "not golden" -q` | 7 passed (Fase A+B, amb hub-api) |

## Automatitzat

```bash
./scripts/smoke-local.sh
```

## Notes

- Python local: 3.12.12 via pyenv (`.python-version` + `.venv`)
- Mongo host: **27018** (legacy harness usa 27017)
- Repos paquet: commit/push des de `packages/max-api/`, etc.
