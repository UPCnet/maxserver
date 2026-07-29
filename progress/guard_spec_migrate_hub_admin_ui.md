# Guard (spec) — feature 10 `migrate_hub_admin_ui`

**Veredicto:** APPROVED

## Resumen

El spec define un flujo auth coherente con el stack existente (BFF hub-api → max-auth password grant, sesión SPA con headers `X-Oauth-*`, `checktoken` en `/api/auth/me`, RBAC Manager heredado de feature 9). La semántica token-en-JS/sessionStorage está documentada como paridad legacy. Impersonate (`token-bypass`, G-C1) queda explícitamente fuera de MVP. No hay hallazgos CRITICAL/HIGH sin mitigación aceptada; quedan recomendaciones MEDIUM en contrato BFF y `returnUrl` para el implementer.

## Hallazgos

| ID | Severidad | OWASP | Hallazgo | Ubicación en spec | Recomendación |
|----|-----------|-------|----------|-------------------|---------------|
| G-S1 | MEDIUM | A03 | Contrato `POST /api/auth/login` sin límites de validación explícitos (`domain`, `username`, `password`: longitud máx., charset dominio, rechazo de campos extra) | RF-2, §4 «hub-api — nuevos endpoints auth» | Añadir a RF-2 o §4: Pydantic con `domain` ∈ `hub.domains` + regex nombre dominio (`^[a-z0-9_-]+$`); `username`/`password` MaxLength; body extra → 422 |
| G-S2 | MEDIUM | A01 | `returnUrl` en RF-8 sin whitelist → riesgo open redirect post-login si el router acepta URL absoluta externa | RF-8 | Restringir `returnUrl` a rutas relativas internas (`/^\/(login\|[a-z0-9_-]+(\/.*)?)?$/`); ignorar o rechazar URLs con scheme/host |
| G-S3 | MEDIUM | A07 | `POST /api/auth/login` sin rate limiting / lockout — superficie brute-force (password grant) | RF-2, §7 | [INFO brownfield] Paridad feature 9 (rate limit `/api/*` → debt PRE); documentar en §7 como G-7 opcional |
| G-S4 | MEDIUM | A09 | Sin requisito explícito de no registrar `password` ni `X-Oauth-Token` completo en logs hub-api BFF | §4 auth router | Añadir nota seguridad §4: logs solo `domain` + `username` (agregado); nunca credenciales ni token |
| G-S5 | LOW | A08 | Token OAuth en `sessionStorage` + respuesta login JSON — exposición vía XSS (misma semántica legacy `ng-hub-info`) | RF-4, RF-5, nota §4 línea 140 | Mantener `sessionStorage` (no `localStorage`); CSP headers nginx → debt PRE; revocación RN-13 disponible |
| G-S6 | LOW | A01 | API explorer RF-18 permite métodos destructivos (DELETE/PUT) con token de sesión — paridad legacy `/info/api` tester | RF-18 | [INFO] Aceptable MVP: permisos acotados por max-api para el actor OAuth; no proxy a hosts arbitrarios (path relativo a `max_server_url`) |
| G-S7 | LOW | A05 | CORS legacy `Access-Control-Allow-Origin: *` + `Allow-Credentials: true` (snippets nginx) — combinación inválida si se migran cookies httpOnly | RF-25, G-6 | MVP OK con auth por headers (no cookies); G-6 ya apunta iteración 2 — coordinar allowlist origins al pasar a httpOnly |
| G-S8 | INFO | A05 | `X-Oauth-Domain` requerido por hub-api (RN-31) no figura en `cors-headers.conf` snippets | RF-5, RF-14 | MVP: llamadas hub-api same-origin `:8882` — sin preflight CORS; añadir header a snippets si hub-admin y hub-api divergen de origen en PRE |
| G-S9 | INFO | A04 | Impersonate Manager deferido correctamente; legacy `token-bypass` acotado por G-C1 (IPs) | §2 NO entra, G-1, §7 | Mantener defer; si negocio exige PRE: spec separado con `require_manager` + auditoría G-C1, nunca exponer `token-bypass` al browser |

## Checklist de diseño

- [x] Modelo de permisos explícito — Manager hub para mutaciones `/api/*` (RF-12, RN-30/31 vía feature 9)
- [x] Auth BFF valida dominio en Mongo antes de OAuth (RF-2)
- [x] Scope OAuth `widgetcli` obligatorio (RF-2, RN-1)
- [x] Sesión validada con `checktoken` (`GET /api/auth/me`, RF-6; cache 60s RN-2)
- [x] Mensaje error credenciales genérico — anti-enumeración (RF-8)
- [x] Token no persistido en `localStorage` MVP (nota §4; G-3 Remember me defer)
- [x] Aislamiento tenant smoke documentado (RF-28, G-4 multi-domain `sessionStorage`)
- [x] Impersonate / `token-bypass` fuera de alcance MVP (§2, G-1)
- [x] CORS existente referenciado para max-api cross-port (RF-25)
- [x] Sin secretos hardcoded en spec (credenciales smoke vía `instances.ini.dev` / entorno)
- [ ] Validación DTO login BFF en contrato API ← G-S1
- [ ] Whitelist `returnUrl` post-login ← G-S2
- [ ] Política no-log credenciales/tokens BFF ← G-S4

## Cobertura vs feature 9 (`guard_spec_migrate_hub_api_admin`)

| Garantía feature 9 | Feature 10 spec | Estado |
|--------------------|-----------------|--------|
| checktoken obligatorio en `/api/*` | Cliente SPA envía `X-Oauth-*`; `/api/auth/me` valida token | OK |
| Manager RBAC desde Mongo, no headers | RF-12 toggle Manager; admin usa hub-api feature 9 | OK |
| Dominio en header `X-Oauth-Domain` | RF-5, RF-14 interceptor | OK |
| `/info` público sin auth | Sin cambio (RF-23) | OK |
| Rate limit `/api/*` debt | Login BFF sin rate limit (G-S3) | Defer coherente |

## Cobertura vs legacy (`login.py`, `impersonation.py`, `hub.js`)

| Vector | Legacy | Spec | Estado |
|--------|--------|------|--------|
| Login password → Osiris | `Connector.authenticate` | `POST /api/auth/login` BFF | OK |
| Sesión dominio | Pyramid `request.session[domain]` | `sessionStorage hub.session.{domain}` | OK paridad |
| Headers hub-api | `X-Oauth-Domain` + token | `oauth.interceptor.ts` RF-5 | OK |
| Headers max-api | Username + token + scope (sin Domain) | `max-api.client.ts` RF-16..RF-20 | OK |
| Impersonate Manager | `token-bypass` + permiso `impersonate` | Defer G-1 | OK (bloqueado MVP) |
| API tester | Endpoint explorer legacy | RF-18 REST tester MVP | OK paridad acotada |

## Cambios requeridos (no bloquean APPROVED — recomendados antes de `spec_ready`)

1. **RF-2 / §4:** Añadir contrato de validación Pydantic para login (dominio registrado, límites username/password).
2. **RF-8:** Whitelist `returnUrl` — solo rutas relativas bajo el SPA hub-admin.
3. **§4 o §7:** Nota «no loguear password ni token» + opcional G-7 rate limit login (debt PRE).

## Recomendaciones implementer (Modo B)

- `auth.guard.ts`: no navegar a `returnUrl` sin validación local (defensa en profundidad aunque el spec se actualice).
- API tester: renderizar respuestas JSON con binding texto (`<pre>` / pipe), nunca `innerHTML` con cuerpo de respuesta.
- Interceptor: fijar `X-Oauth-Domain` desde sesión del dominio de la ruta activa, no desde input usuario (evitar confusión multi-tenant G-4).
- Tests: `test_auth_login.py` — 401 uniforme dominio inválido vs credenciales inválidas (mismo mensaje RF-8); dominio inexistente no debe llamar a max-auth.
