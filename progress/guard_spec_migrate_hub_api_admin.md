# Guard (spec) — feature 9 `migrate_hub_api_admin`

**Veredicto:** APPROVED

## Resumen

Auth API via checktoken (no confiar solo en headers); RBAC Manager por dominio; syncacl publica a Redis con tenant matching (patrón G-C4 feature 6). Sin secretos en respuestas de error.

## Hallazgos

| ID | Severidad | Hallazgo | Mitigación en spec |
|----|-----------|----------|-------------------|
| G-S1 | HIGH | Admin REST sin checktoken → suplantación | RF-7 obligatorio |
| G-S2 | MEDIUM | Confusión `restricted` MAX vs Manager hub | RF-29, manual seed |
| G-S3 | MEDIUM | syncacl tenant mismatch Redis | Reutilizar patrón `_tenant_matches` workers; domain en path = tenant |
| G-S4 | MEDIUM | LDAP expansion syncacl — datos personales en logs | RF-23: logs agregados; verbose opcional |
| G-S5 | LOW | Exceptions API lee filesystem | RF-26: path configurable; no path traversal en `{hash}` |
| G-S6 | INFO | Bug legacy `deployments['test']` | RF-13: corregir, no replicar |

## Checklist diseño

- [x] Permisos explícitos Manager vs Authenticated (execute_service)
- [x] OAuth scope `widgetcli` (RN-1)
- [x] Sin Rabbit/AMQP nuevo
- [x] Mongo `hub` aislado de `max_{instance}`
- [x] `/info` público sin auth (ushare)

## Recomendaciones implementer

- Validar `hash` en exceptions con regex alfanumérico (evitar path traversal).
- Rate limit `/api/*` — debt PRE.
- No loguear `X-Oauth-Token` completo.
