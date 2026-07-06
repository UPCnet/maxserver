# Fase B — max-workers skeleton (2026-06-29)

## Implementat

- `packages/max-workers/`: Celery 5 + Redis broker
- Tasks stub: `persist_message`, `notify_chat`, `notify_activity`, `process_acl`
- 12 tenants stub (`instances.py`) amb `restricted_user` per spec §5
- `GET /health` :8770 (broker + tasks registered)
- Docker entrypoint: health + celery worker

## Smoke

```bash
docker compose up -d --build max-workers redis max-api
curl http://localhost:8770/health
pytest packages/max-workers/tests -q
pytest tests/contract/v3/test_phase_b_workers.py -q
```

## Pendent

- REST calls reals a max-api
- Firebase FCM (`cloudapis.ini`)
- Redis consumer bindings (feature 4 integration)
- maxtweety profile opcional

## Commit

```bash
cd packages/max-workers && git add -A && git commit -m "feat: Celery skeleton conversations/push/syncacl (Fase B)"
git push origin develop
cd ~/Development/Plone/max-platform && git add -A && git commit -m "feat: max-workers compose + contract tests"
git push origin develop
```
