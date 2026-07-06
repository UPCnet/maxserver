# Guard (code) — feature 5 `migrate_apps_plan` (re-auditoría POST-FIX)

**Veredicto:** APPROVED

## Resumen

Re-auditoría tras fixes RN-14 (revoke `restricted_user`), RN-16 (`can_flag_activity` + Manager + permís `flag`), RN-1 (scope `widgetcli`), G-C1 (nginx `allow/deny` + `TOKEN_BYPASS_ALLOWED_IPS` / `bypass_ip.py`), RN-2 (cache checktoken 60s) i tests unitaris. Els **tres hallazgos HIGH** de la passada anterior estan tancats amb defensa en profunditat i cobertura de test. Resten MEDIUM/LOW de hardening PRE (CORS, IDOR descàrregues, rate limit, security headers) — **deferits explícitament** per MVP local; no bloquegen aquesta aprovació guard.

**Gate:** `./init.sh` maxserver — **OK** (exit 0, 2026-07-02).

**Tests seguritat (max-platform):** 13/13 passed — `test_bypass_ip`, `test_token_bypass_endpoint`, `test_restricted_revoke`, `test_flag_permissions`, `test_auth_oauth`.

---

## 1. Hallazgos — estat post-fix

| ID | Severidad previa | Estat | Verificació |
|----|------------------|-------|-------------|
| **G-C1** | HIGH | **CERRADO** | `deploy/nginx/conf.d/max-auth.conf:17-23` — `allow` loopback + RFC1918 + `deny all`. `oauth.py:55-58` — `client_ip_allowed()` + `TOKEN_BYPASS_ALLOWED_IPS`. Tests: `test_token_bypass_endpoint.py`, `test_bypass_ip.py`. |
| **G-C2** | HIGH | **CERRADO** | `tokens.py:133-136` — `revoke_token()` retorna `False` si `username == restricted_user`. Test: `test_restricted_revoke.py`. |
| **G-C3** | HIGH | **CERRADO** | `activity_writes.py:326-348` — `can_flag_activity()`: requereix context, rol Manager (`security.roles`) o permís `flag` a subscripció. `activities.py:198-218` — 403 abans de flag/unflag. Tests: `test_flag_permissions.py` (4 casos). |
| G-C7 | MEDIUM | **CERRADO** | `auth.py:35-37` — rebutja scope ≠ `widgetcli` amb 403. Test: `test_auth_oauth.py::test_require_oauth_rejects_invalid_scope`. |
| G-C17 | INFO | **CERRADO** | `auth.py:39-51` — cache TTL `OAUTH_CACHE_TTL_SECONDS` (default 60s). Test: `test_require_oauth_uses_checktoken_cache`. |
| G-C4 | MEDIUM | **DEFERRED PRE** | Descàrregues file/image encara sense ACL de visibilitat (`activities.py:224-277`). OAuth requerit però IDOR per `activity_id` conegut. |
| G-C5 | MEDIUM | **DEFERRED PRE** | CORS `*` + credentials — paritat legacy; allowlist PRE. |
| G-C6 | MEDIUM | **DEFERRED PRE** | Sense rate limit `/token`. |
| G-C8–G-C11 | MEDIUM | **DEFERRED PRE** | Content-Disposition, DoS memoria upload, MethodOverride PUT/PATCH, security headers nginx. |
| G-C12–G-C15 | LOW | **DEFERRED PRE** | `/docs` obert, JWT store sense `jwt.decode`, MIME allowlist, RF-6 doc JWT. |
| G-C16 | INFO | **ACCEPTAT** | Password grant — fora d'alcance spec §2. |

### Nota defensa en profunditat G-C1 [INFO]

`token_bypass_endpoint` usa `request.client.host`, no `X-Real-IP` / `X-Forwarded-For`. Darrere nginx, max-auth veu la IP del contenidor proxy (RFC1918) — el **control efectiu del client extern** és la capa nginx (`$remote_addr`). Acceptable per arquitectura legacy (Chandler → bypass des de xarxa interna). PRE: no exposar `MAX_AUTH_PORT` públicament; només vhost nginx + `allow/deny` ops.

---

## 2. Cumplimiento security specs (`specs/migrate_apps/spec.md`)

| Requisito spec | Implementación post-fix | Estado |
|----------------|-------------------------|--------|
| §6 `/token-bypass` solo IPs `bypass_ips` | nginx `allow/deny` + `TOKEN_BYPASS_ALLOWED_IPS` | **CUMPLE** (MVP local) |
| §6 RN-14 service accounts | `revoke_token()` rebutja `restricted_user` | **CUMPLE** |
| §6 scope `widgetcli` (RN-1) | `require_oauth` 403 si scope ≠ `widgetcli` | **CUMPLE** |
| §6 cache checktoken 60s (RN-2) | `_token_cache` + TTL configurable | **CUMPLE** |
| RN-16 permisos `flag` | `can_flag_activity` + router 403 | **CUMPLE** |
| Uploads / descàrregues | Size limit OK; ACL descàrrega pendent | **PARCIAL** — G-C4 deferred |
| CORS / security headers PRE | Legacy parity | **DEFERRED PRE** — G-C5, G-C11 |
| RF-6 JWT secret doc | `.env.example` + checklist parcial | **PARCIAL** — no bloqueant MVP |

---

## 3. Cobertura vs auditoría anterior

| Garantía | Passada 1 | Post-fix |
|----------|-----------|----------|
| token-bypass firewalled | ❌ | ✅ |
| restricted_user no revocable | ❌ | ✅ |
| Permisos flag (RN-16) | ❌ | ✅ |
| Scope widgetcli (RN-1) | ❌ | ✅ |
| Cache checktoken 60s (RN-2) | ❌ | ✅ |
| OAuth headers + checktoken | ✅ | ✅ |
| LDAP filter escaping | ✅ | ✅ |

No existe `progress/guard_spec_migrate_apps.md`; contrast directe amb `specs/migrate_apps/spec.md` §6–7 i `specs/DOMAIN.md`.

---

## 4. Checklist de diseño (post-implementación)

- [x] Modelo OAuth headers (`X-Oauth-Token`, `X-Oauth-Username`, `X-Oauth-Scope`)
- [x] Validación LDAP con escape de filtros
- [x] Secrets vía variables de entorno
- [x] **token-bypass restringido por IP** (nginx + app)
- [x] **Revoke protegido para service accounts** (RN-14)
- [x] **ACL flag/unflag** (RN-16: Manager + permís `flag` + context obligatori)
- [x] Validación scope `widgetcli` en max-api (RN-1)
- [x] Cache checktoken TTL (RN-2)
- [ ] Autorización en descarga de ficheros ← G-C4 deferred PRE
- [ ] CORS allowlist en PRE ← G-C5 deferred
- [ ] Security headers nginx ← G-C11 deferred
- [ ] Rate limit `/token` ← G-C6 deferred
- [ ] Sanitización filename Content-Disposition ← G-C8 deferred

---

## 5. Dependencias

`pip audit` no ejecutado en este entorno. Sin deps nuevas críticas introducidas por los fixes (solo lógica app + nginx). Deuda baseline preexistente no re-evaluada en este diff.

---

## 6. Condiciones PRE/PRO (no bloquean APPROVED guard MVP local)

1. **G-C4:** ACL visibilitat abans de servir file/image.
2. **G-C5 + G-C11:** CORS allowlist + cabeceras seguridad nginx staging.
3. **G-C6:** Rate limiting `/token`.
4. **G-C1 ops:** Ajustar `allow/deny` nginx i `TOKEN_BYPASS_ALLOWED_IPS` a IPs Chandler reals; no bind públic de `max-auth:8080`.
5. **G-C8:** Sanitizar `filename` en Content-Disposition.

---

## 7. Cambios requeridos

**Ninguno bloqueante** para cierre guard code MVP local. Items §6 antes de cutover PRE/PRO.
