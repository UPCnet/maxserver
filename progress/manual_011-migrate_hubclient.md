# Manual smoke — feature 11 migrate_hubclient

Cliente Python en `max-platform/packages/hub-client`. Sin UI — verificación pytest + smoke opcional contra hub-api local.

## Prerequisitos (stack hub ya levantado)

Si no tienes hub-api en `:8882` (feature 10):

```bash
cd max-platform && python scripts/seed-hub-mongo.py --defaults ../maxserver/config/templates/ulearnhub_defaults.json --hub-info config/hub-info.json.dev --instances-ini config/instances.ini.dev --mongo-uri mongodb://localhost:27018
cd max-platform && docker compose up -d
curl -s http://localhost:8882/info | jq 'keys | length'
```

---

## 1. Tests unitarios (obligatorio)

```bash
cd max-platform/packages/hub-client
pip install -e ".[dev]"
pytest -q
```

Esperado: **11 passed, 1 skipped** (el skipped es el test `integration`).

---

## 2. Smoke Python interactivo (opcional, sin docker)

```bash
cd max-platform/packages/hub-client
python -c "
from hub_client import get_max_url_from_hub_domain, HubClient, MaxClient

# Flat contract (fixtures en tests; mismo shape que hub-api seed)
url = get_max_url_from_hub_domain('http://localhost:8882', 'abacus')
print('abacus max_url:', url)

client = HubClient('abacus', hub='http://localhost:8882')
client.set_actor('restricted')
client.set_token('test-token')
h = client.oauth2_auth_headers()
assert h['X-Oauth-Domain'] == 'abacus'
print('X-Oauth-Domain OK:', h['X-Oauth-Domain'])
"
```

---

## 3. Integración live contra hub-api (opcional)

Con docker hub-api + nginx en `:8882`:

```bash
cd max-platform/packages/hub-client
HUB_CLIENT_INTEGRATION=1 pytest -m integration -q
```

Esperado: test `test_integration_hub_info_flat_abacus` **passed** (lee `/info` real).

---

## 4. Paridad maxscripts (from_hub_domain)

```bash
cd max-platform/packages/hub-client
python -c "
from hub_client import MaxClient
c = MaxClient.from_hub_domain('abacus', hub='http://localhost:8882')
print('url:', c.url)
print('oauth_server:', c.oauth_server)
"
```

Requiere max-api accesible en la URL que devuelve `/info` (p. ej. `http://localhost:8000/abacus/info`).

---

## Checklist cierre

| Paso | RF | Estado |
|------|-----|--------|
| pytest unitarios | RF-1..RF-6 | ✅ 11 passed |
| headers `X-Oauth-Domain` | RF-4 | ✅ test_client |
| nested legacy `domains{}` | RF-6 | ✅ test_info |
| integración `:8882` | opcional | defer / `HUB_CLIENT_INTEGRATION=1` |
| `docs/hub-client.md` | docs ops | ✅ |
