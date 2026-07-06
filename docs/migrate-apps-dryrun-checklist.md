# Migrate apps — dry-run checklist (JWT + PRE smoke)

Checklist operatiu per la feature 5 `migrate_apps_plan` abans del cutover PRE/PRO.

## 1. Estratègia JWT (RF-6)

### Opció A — Preservar secrets (recomanada per cutover sense re-login massiu)

1. Abans del restore Mongo PRE/PRO, exportar per cada tenant actiu:
   - `osiris.jwt.secret` (legacy `[osiris-config] secret` / `instances.ini`)
   - `osiris.jwt.algorithm` (típic `HS256`)
   - `osiris.jwt.expiry` (típic `0` — sense TTL, RN-17)
2. Configurar `JWT_SECRET` / `JWT_ALGORITHM` / `JWT_EXPIRY_SECONDS` a max-auth per instància o global segons desplegament.
3. Verificar que tokens existents a `osiris_{tenant}.tokens` continuen vàlids amb `POST /{instance}/checktoken`.

### Opció B — Rotació de secret (requereix re-login)

1. Canviar `JWT_SECRET` a max-auth.
2. Planificar finestra de manteniment: tots els usuaris han de tornar a fer login (widget, ushare, workers).
3. **Service accounts (`restricted_user`, RN-14):** re-emetre token via `/token-bypass` des de IP autoritzada; **no** es poden revocar via `/revoke`.

### Service accounts per tenant

| Instància | `restricted_user` (exemple dev) | Acció post-rotació |
|-----------|----------------------------------|--------------------|
| abacus | `restricted` | Re-emitir bypass token + actualitzar `restricted_user_token` a ops |
| medichem | `srv_ushare` | Idem |
| … | Veure `config/instances.ini` | Idem per 12 dominis PRO |

## 2. Seguretat OAuth (G-C1)

### token-bypass

- **nginx:** `deploy/nginx/conf.d/max-auth.conf` — `allow/deny` per IP (local: RFC1918 + loopback; PRE: IPs ops).
- **max-auth:** `TOKEN_BYPASS_ALLOWED_IPS` al `.env` (CSV d'IPs/CIDR).
- **Verificació:**
  ```bash
  # Des de IP no autoritzada → 403
  curl -X POST "http://localhost:8881/abacus/token-bypass" \
    -d "username=restricted&scope=widgetcli&grant_type=password"
  ```

### restricted_user (RN-14)

```bash
# Emissió bypass (IP autoritzada)
curl -X POST "http://localhost:8881/abacus/token-bypass" \
  -d "username=restricted&scope=widgetcli&grant_type=password"

# Revoke ha de fallar silenciosament (204 sense esborrar)
curl -X POST "http://localhost:8881/abacus/revoke" \
  -d "access_token=<token>&username=restricted" -w "\nHTTP: %{http_code}\n"
```

## 3. Smoke PRE (§9 spec — pendent ops)

Entorn: `https://hubpre.upc.edu/info` · Tenants PRE: abacus, enginyersbcn, miranza, provital, xaradpd, unite.

| Pas | Comanda / acció | OK |
|-----|-----------------|----|
| Hub `/info` 6 tenants | `curl -s https://hubpre.upc.edu/info \| jq 'keys'` | [ ] |
| OAuth PRE tenant pilot | `curl -X POST https://oauthpre.upcnet.es/unite/token ...` | [ ] |
| max-api timeline | GET timeline amb headers OAuth | [ ] |
| Widget embed | Timeline + post + like + upload | [ ] |
| Contract tests PRE | `MAX_API_BASE_URL=... pytest tests/contract/v3/ -v` | [ ] |

## 4. Smoke local abacus (MVP — verificat 2026-07-02)

```bash
cd max-platform && docker compose up -d --build max-api max-auth nginx
./scripts/smoke-nginx.sh
export MAX_TEST_PASSWORD='<LDAP>'
pytest tests/contract/v3/test_phase_c_abacus.py -v
cd packages/max-api && pytest -q
cd ../max-auth && pytest -q
```

## 5. Rollback (RF-8)

1. Revertir DNS/nginx a stack legacy (everdell).
2. Mongo intacte — no cal rollback de dades.
3. Tokens emesos per max-auth queden invalidats si es reverteix JWT secret.

## 6. CI contract tests (RF-5)

Workflow: `max-platform/.github/workflows/contract-tests.yml`

- Executa pytest contract v3 en push/PR.
- Requereix secrets CI: `MAX_TEST_PASSWORD`, URLs PRE quan s'activi gate PRE.
