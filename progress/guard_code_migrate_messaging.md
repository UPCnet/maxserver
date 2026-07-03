# Guard (code) — feature 4 `migrate_messaging_plan` (re-auditoría POST-FIX)

**Veredicto:** APPROVED

## Resumen

Re-auditoría tras eliminar la suscripción tenant-wide `activity:{tenant}:*` en `_handle_subscribe`. **G-C1 (HIGH) cerrado:** ya no hay difusión de actividad de todo el tenant a cualquier usuario STOMP conectado. El chat (RF-3/RF-4) sigue intacto vía `user:{tenant}:{user}:inbox`. La entrega activity realtime queda **diferida** hasta RF-8/`topology-reconcile` (comentario explícito L204-205) — gap funcional M1 aceptado, no filtración. G-C2..G-C6 se **deferen a PRE/PRO** con el mismo criterio que feature 5 (`guard_code_migrate_apps.md` §6): hardening ops/local Docker, no bloquean cierre guard MVP local.

**Gate:** `./init.sh` maxserver — **OK** (exit 0, 2026-07-03).

**Tests:** revisión estática post-fix; `pytest` no ejecutado en este entorno. Tests unitarios presentes en `max-realtime/tests/` (`test_tenant_isolation`, `test_auth_login`, namespaces).

**Nota:** no existe `progress/guard_spec_migrate_messaging.md`; contrast directe amb `specs/migrate_messaging/spec.md` RF-1..RF-5 y `progress/impl_migrate_messaging.md`.

---

## Hallazgos — estado post-fix

| ID | Severidad previa | Estado | Verificación |
|----|------------------|--------|--------------|
| **G-C1** | **HIGH** | **CERRADO** | `_handle_subscribe` (L187-205) solo arranca `_listen_user_inbox`; **no** invoca `_listen_activity_feed`. Comentario RF-8 documenta la restricción. Sin `psubscribe("activity:{instance}:*")` en el path activo. |
| G-C2 | MEDIUM | **DEFERRED PRE** | Redis sin password + `REDIS_HOST_PORT` en host (`docker-compose.yml:14-17`). Aceptable MVP local; checklist PRE: red interna + `requirepass`/ACL. |
| G-C3 | MEDIUM | **DEFERRED PRE** | Sin límite frame STOMP ni rate limit (`gateway.py` parse_frame + `json.loads`). Hardening antes cutover staging. |
| G-C4 | MEDIUM | **DEFERRED PRE** | `checktoken` GET con `access_token` en query (`auth.py:38-47`) — paritat legacy Osiris; migrar POST/Bearer + logs sin query en PRE. |
| G-C5 | LOW | **DEFERRED PRE** | `token-bypass` RFC1918 — paritat feature 5 APPROVED; restringir IPs ops PRE. |
| G-C6 | INFO | **ACCEPTAT** | Whitelist routing keys + validación content max-api; sin cambio. |
| G-C7 | INFO | **NOU** | `_listen_activity_feed` (L93-115) queda **código muerto** (no referenciado). Recomendable eliminar en chore para evitar reintroducción accidental; no bloqueante. |

---

## Cobertura vs spec (post-fix)

| Garantía spec | Implementación | Estado |
|---------------|----------------|--------|
| RF-1 CONNECT + checktoken scope `widgetcli` + cache 60s | `auth.py` + `gateway.py:141-147` | **CUMPLE** |
| RF-2 només `{username}.publish/subscribe` | `namespaces.py` + `assert_user_namespace` + tests | **CUMPLE** |
| RF-3 SEND → Redis `chat:{tenant}:{convId}:in` | `gateway.py:208-231` | **CUMPLE** |
| RF-4 notify → inbox → STOMP subscribe | worker + `_listen_user_inbox` | **CUMPLE** (local) |
| RF-5 activity → subscriptors context | API publica `activity:{tenant}:{hash}`; gateway **no** reenvía (pendiente RF-8) | **PARCIAL M1** — sin filtración tenant-wide |
| Cross-tenant Redis + login domain | Prefix `chat:/user:/activity:` + `parse_login` mismatch | **CUMPLE** |
| token-bypass IP (feature 5) | nginx + `TOKEN_BYPASS_ALLOWED_IPS` | **CUMPLE** (MVP; G-C5 deferred PRE) |
| A01 activity leak tenant-wide | Eliminado psubscribe en SUBSCRIBE | **CUMPLE** ← fix G-C1 |

---

## Checklist de diseño (post-implementación)

- [x] Modelo OAuth gateway: checktoken abans CONNECT
- [x] Validación namespace STOMP RF-2 (publish/subscribe per usuari sessió)
- [x] Aïllament tenant: prefix Redis + validació `login` `{instance}:{user}`
- [x] Sender xat des de sessió autenticada, no del body client
- [x] **No difusió activity tenant-wide** (G-C1 cerrado; delivery per-context → RF-8)
- [ ] Redis no accessible des de fora del cluster / amb auth ← G-C2 deferred PRE
- [ ] Límits STOMP/JSON anti-DoS ← G-C3 deferred PRE
- [x] token-bypass restringit per IP (heretat feature 5)
- [ ] Tests integració RF-2 SUBSCRIBE foreign namespace (només unit `assert_user_namespace`)
- [ ] Eliminar `_listen_activity_feed` mort ← G-C7 chore opcional

---

## Dependencias (audit)

No ejecutado `pip audit` en este entorno. Sin deps nuevas críticas en el diff post-fix.

---

## Condiciones PRE/PRO (no bloquean APPROVED guard MVP local)

1. **RF-8 / RF-5:** Implementar entrega activity filtrada per `subscribedTo[]` (inbox per context o subscripcions derivades de `topology-reconcile`); **no** reactivar `psubscribe` tenant-wide.
2. **G-C2:** Redis solo red interna, password/ACL; no exponer puerto al host en staging/PRO.
3. **G-C3:** Límite tamaño frame STOMP + body JSON; rate limit CONNECT/SEND.
4. **G-C4:** checktoken POST o header Bearer; logs sin token en query.
5. **G-C5:** Ajustar `TOKEN_BYPASS_ALLOWED_IPS` y nginx a IPs reales de workers/Chandler.
6. Contract tests E2E: RF-2 cross-user SUBSCRIBE, RF-5 no-leak activity post RF-8.

---

## Cambios requeridos

**Ninguno bloqueante** para cierre guard code MVP local. Items §Condiciones PRE/PRO antes de cutover PRE/PRO.
