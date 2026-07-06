# Fase B — max-realtime skeleton (2026-06-26)

## Implementat

- `packages/max-realtime/`: WebSocket `/{instance}/ws`, STOMP CONNECT shim
- OAuth via max-auth `checktoken` (login + passcode)
- Redis ping a `/health`
- Mapatge channel helper `chat:{tenant}:{convId}:in` (spec §6)
- 6 tests unitaris + 2 contract tests

## Smoke

```bash
docker compose up -d --build max-realtime redis max-auth
curl http://localhost:8765/health
pytest packages/max-realtime/tests -q
pytest tests/contract/v3/test_phase_b_realtime.py -q   # stack en marxa
```

## Pendent

- SUBSCRIBE/SEND → Redis pub/sub real
- Celery consumers (max-workers)
- nginx `/{instance}/stomp` cutover
- Paritat RF-3..RF-5

## Commit

```bash
cd packages/max-realtime && git add -A && git commit -m "feat: STOMP WS skeleton + OAuth (Fase B)"
git push origin develop
cd ~/Development/Plone/max-platform && git add -A && git commit -m "feat: max-realtime compose + contract tests"
git push origin develop
```
