# Guard (code) — feature 11 `migrate_hubclient`

**Veredicto:** PASS

## Resumen

Cliente Python ops de descubrimiento `/info` y cabeceras OAuth (`X-Oauth-Domain`). Superficie acotada: `requests.get` con timeout, sin credenciales embebidas (RNF-2), tokens solo en memoria/headers sin logging. Riesgos SSRF y fail-soft en HTTP son **paridad legacy hubclient/maxclient** y aceptables en el contexto scripts ops documentado; ningún hallazgo CRITICAL/HIGH bloqueante en el diff.

**Gate:** `./init.sh` maxserver — **OK** (exit 0, 2026-07-14).

**Tests:** 11 passed (informado implementer); revisión estática del paquete `max-platform/packages/hub-client`.

**Nota:** no existe `progress/guard_spec_migrate_hubclient.md`; contrast directe amb `specs/migrate_hubclient/spec.md` RF-1..RF-6, RNF-1..RNF-3 y `progress/impl_011-migrate_hubclient.md`.

---

## Hallazgos

| ID | Severidad | OWASP/CWE | Hallazgo | Archivo:línea | Recomendación |
|----|-----------|-----------|----------|---------------|---------------|
| G-C1 | MEDIUM | A10 SSRF | `hub_url` / `max_url` arbitrarios → `requests.get` sin allowlist de host | `info.py:23-26`, `info.py:46-53` | Documentar en `docs/hub-client.md` que `HUB_URL` y URLs son **entrada de confianza ops**; no usar con input de usuario web. Opcional debt: validar esquema `http(s)` y bloquear RFC1918/metadata si el caller no es de confianza. |
| G-C2 | MEDIUM | A10 SSRF | `requests.get` sigue redirects por defecto; hub malicioso podría redirigir a IP interna | `info.py:26` | Paridad legacy. Mitigación PRE: `allow_redirects=False` o allowlist de hosts destino si el cliente se expone a URLs no operadoras. |
| G-C3 | LOW | A04 | Códigos HTTP distintos de 200/500/502 devuelven `{}` sin error (fail-soft) | `info.py:34-44` | Puede enmascarar 401/403 y forzar fallback `default_maxserver_url` si existiera en respuesta parcial. Aceptable MVP; considerar `raise RequestError` en 4xx/5xx no contemplados. |
| G-C4 | LOW | A03 | `domain` sin validación al construir `{default_maxserver}/{domain}` | `info.py:82-84` | Validar `domain` con regex `^[a-zA-Z0-9._-]+$` (tenant id) antes de interpolar path. |
| G-C5 | INFO | — | Confianza en `max_server_url` devuelto por `/info` del hub | `info.py:77-80`, `client.py:49-51` | Modelo de confianza heredado; el hub es fuente autoritativa (spec §1). |
| G-C6 | INFO | A02 | Tokens OAuth en headers `X-Oauth-*`, almacenados en atributos de instancia | `client.py:39,73-83,145-153` | Correcto para cliente ops; no hay `__repr__` ni logs que filtren token. Mantener sin logging de cabeceras en consumidores. |
| G-C7 | INFO | A06 | `pip audit` no ejecutado en este entorno | `pyproject.toml:11-13` | Única dep runtime `requests>=2.32.0`; sin deps nuevas críticas evidentes en el diff. Ejecutar audit en CI max-platform. |

---

## Cobertura vs spec / guard_spec

| Garantía spec | Implementación | Estado |
|---------------|----------------|--------|
| RNF-2 Sin credenciales embebidas; `HUB_URL` configurable | `DEFAULT_HUB_SERVER = os.getenv("HUB_URL", ...)` | **CUMPLE** |
| RNF-3 Tests sin red por defecto | Unit tests con `patch("requests.get")`; integration con `HUB_CLIENT_INTEGRATION=1` | **CUMPLE** |
| RF-4 `X-Oauth-Domain` en OAuth headers | `client.py:76-83`, `client.py:145-153` | **CUMPLE** |
| RF-1..RF-3 Resolución flat + nested + fallback | `info.py:56-86` | **CUMPLE** |
| RF-5 `oauth_server` desde max `/info` | `client.py:54-58`, `client.py:134-137` | **CUMPLE** |
| Timeout en peticiones HTTP | `info.py:26` (`timeout=30`) | **CUMPLE** |
| TLS verify por defecto (requests) | Sin `verify=False` | **CUMPLE** |

---

## Checklist de diseño (post-implementación)

- [x] Sin secretos hardcoded en código ni fixtures de prod
- [x] `HUB_URL` vía entorno (RNF-2)
- [x] Tokens OAuth no logueados en el paquete
- [x] Tests unitarios aislados de red
- [ ] Allowlist / validación URL hub (entrada no confiable) ← G-C1/G-C2 deferred ops/PRE
- [ ] Fail-hard en HTTP 4xx/5xx no contemplados ← G-C3 deferred
- [ ] Validación formato `domain` ← G-C4 deferred chore
- [x] Sin `verify=False` ni desactivación TLS

---

## Dependencias (audit)

`pip audit` / `pip-audit` no ejecutado (entorno sin herramienta instalada). Dependencia runtime única: `requests>=2.32.0`. Sin incremento de deuda de seguridad conocida respecto baseline brownfield (`security_max_high: 39`).

---

## Condiciones PRE/PRO (no bloquean PASS guard MVP local)

1. Documentar explícitamente en `docs/hub-client.md` el **modelo de confianza**: solo URLs de hub/max operadas por el equipo.
2. Si el cliente se usa desde servicios con input externo: `allow_redirects=False`, validación host/scheme y opcional bloqueo IPs privadas.
3. Validar `domain` antes de construir URLs de fallback.
4. Integrar `pip-audit` en pipeline max-platform para `packages/hub-client`.

---

## Cambios requeridos

**Ninguno bloqueante** para cierre guard code MVP local. Items §Condiciones PRE/PRO antes de exponer el cliente a URLs no operadoras o cutover staging/PRO.
