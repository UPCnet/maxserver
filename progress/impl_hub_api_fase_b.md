# Fase B — hub-api skeleton (2026-06-26)

## Implementat

- `packages/hub-api/`: FastAPI `GET /info`, `GET /health`
- Seed JSON: 12 dominis actius (`src/hub_api/data/domains_seed.json`)
- Cas especial evca/apdcat (mateix `max_server_url`)
- 4 tests unitaris + 3 contract tests
- `docker-compose.yml`: servei `hub-api` port 8090
- `scripts/smoke-local.sh`

## Smoke

```bash
docker compose up -d --build hub-api   # o tot el stack
curl http://localhost:8090/info
pytest packages/hub-api/tests -q       # 4 passed
pytest tests/contract/v3 -m "not golden" -q  # 7 passed (amb stack en marxa)
```

## Pendent commit

```bash
cd packages/hub-api && git add -A && git commit -m "feat: skeleton GET /info amb seed 12 dominis (Fase B)"
git push origin develop

cd ~/Development/Plone/max-platform
git add -A && git commit -m "feat: hub-api Fase B al compose + contract tests"
git push origin develop
```

## Següent

- Import seed prod des d'everdell (ops)
- Golden test vs `hub.ulearn.upcnet.es/info`
- max-realtime / max-workers
