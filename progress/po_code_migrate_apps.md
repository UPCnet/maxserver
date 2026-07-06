# Product Owner (code) — feature 5 `migrate_apps_plan`

**Veredicto:** APPROVED

## Resumen

Re-auditoría post-fix (2026-07-02): els **bloquejants de domini** de l'auditoria anterior (PO-C1..C4, PO-C7) estan implementats a `max-platform/packages/max-api` i `max-auth`, amb **tests unitaris** i **documentació JWT** (`docs/migrate-apps-dryrun-checklist.md`). El smoke PRE §9 segueix **pendent ops**, documentat al checklist — coherents amb la decisió humana 2026-06-29 (patró feature 3: MVP local abacus abans de PRE/PRO).

---

## 1. Coherència DOMAIN.md

### Glossari i terminologia

| Terme DOMAIN | Implementació | Estat |
|--------------|---------------|-------|
| **Activitat destacada (`flagged`)** vs **Favorite** | Endpoints i camps separats; `sortBy=flagged` | OK |
| **Subscription** embed (`permissions[]`) | `resolve_contexts()` exigeix `write`; `can_flag_activity()` exigeix `flag` o Manager | OK |
| **Osiris token** / scope `widgetcli` | max-api rebutja scope ≠ `widgetcli` abans de checktoken | OK |
| **Hub domain `/info`** | hub-api seed 12 dominis + tests; desplegament PRE pendent ops | DEFERIT (ops) |

### Trazabilidad RN / RF → código

| RN / RF | Regla / requisito | Implementación | Estado |
|---------|-------------------|----------------|--------|
| **RN-1** | Scope `widgetcli` obligatori; MAX rebutja altres scopes | `max-api/auth.py:35-37` → 403 `forbidden scope` | **OK** |
| **RN-2** | Cache checktoken 60s a MAX | `auth.py:13-51,64-65` + `oauth_cache_ttl_seconds=60` (`config.py:15`) | **OK** |
| **RN-3** | Subscripcions embed | Timeline via `subscribedTo` | OK |
| **RN-4** | Comentaris embed + REST | `add_comment`, endpoints comments | OK |
| **RN-5** | Reutilitzar token vàlid | `TokenStore.retrieve()` (`tokens.py:64-75`) | OK |
| **RN-13** | Revocació usuaris normals | `POST /revoke` + `store.delete()` | OK |
| **RN-14** | Token `restricted_user` **no revocable** | `revoke_token()` retorna `False` sense `delete` si `username == get_restricted_user_for_instance()` (`tokens.py:133-136`) | **OK** |
| **RN-16** | Destacar només amb permís `flag` o rol Manager; **només activitats amb context** | `can_flag_activity()` (`activity_writes.py:326-348`): `contexts` buit → False; `_is_manager()` via col·lecció `security`; permís `flag` a subscripció; enforcement a `activities.py:198-218` | **OK** |
| **RN-17** | JWT sense caducitat (`expiry=0`) | `jwt_expiry_seconds` configurable; `0` sense `exp` | OK |
| **RN-11** | Notificació temps real en publicar | Absent a max-api | DEFERIT (feature 4/6) |
| **RF-3** (spec) | max-auth paridad OAuth + bypass firewalled | Endpoints presents; IP nginx + middleware max-auth | **OK** |
| **RF-4** (spec) | hub-api 12 dominis actius | Fixture + tests | OK (codi) |
| **RF-5** (spec) | Contract tests v3 en CI | `.github/workflows/contract-tests.yml` | OK (codi) |
| **RF-6** (spec) | Doc JWT / re-login | `docs/migrate-apps-dryrun-checklist.md` §1 | **OK** |
| **RF-7** (spec) | Smoke PRE | Checklist §3 amb caselles `[ ]`; execució ops pendent | DEFERIT (decisió humana) |
| **RF-9** (spec) | `./init.sh` ratchet | Verificat impl 2026-07-02 | OK |

### Comparativa legacy RN-16 (verificada)

Legacy (`activity.py:463-489`): permís `flag` a subscripció **o** rol Manager; només activitats amb context.

Nou codi replica la semàntica:

```326:348:max-platform/packages/max-api/src/max_api/activity_writes.py
def can_flag_activity(
    user: dict[str, Any],
    activity_doc: dict[str, Any],
    security_doc: dict[str, Any] | None = None,
) -> bool:
    """Check if user can flag/unflag (legacy: context activities only)."""
    contexts = activity_doc.get("contexts") or []
    if not contexts:
        return False
    ...
    if _is_manager(username, security_doc):
        return True
    for context in contexts:
        ...
        if subscription and _has_flag_permission(subscription):
            return True
    return False
```

**Nota INFO:** el propietari sense permís `flag` ni rol Manager **no pot** destacar (test `test_can_flag_activity_denies_owner_without_context_or_permission`) — alineat amb legacy, no amb la redacció genèrica «propietari/gestor» del glossari DOMAIN.

---

## 2. Gaps business (acceptance criteria)

Font: `feature_list.json` feature 5 + decisió 2026-06-29 (PRE al final, com feature 3).

| Criteri | Estat | Evidència |
|---------|-------|-----------|
| Smoke OAuth + API `/info` + widget embed **en PRE** | ⏸ DEFERIT | `docs/migrate-apps-dryrun-checklist.md` §3; `impl_migrate_apps.md` |
| Hub `/info` PRE validat 6 tenants | ⏸ DEFERIT | Idem |
| Hub `/info` seed PRO 12 dominis actius | ⚠️ Codi OK | hub-api + seed; desplegament PRO pendent ops |
| JWT secret o plan re-login documentado | ✅ | `docs/migrate-apps-dryrun-checklist.md` §1 (opcions A/B + service accounts) |
| `./init.sh` verd (ratchet) | ✅ | impl 2026-07-02 |

**Decisió PO:** PRE no bloqueja tancament de la fase «MVP local abacus + fixes domini» — mateix patró que feature 3 (`progress/current.md` §Decisión 2026-06-29). Ops executa checklist §3 abans de cutover.

---

## 3. Hallazgos (post-fix)

| ID | Severidad | Hallazgo | Archivo | Estado |
|----|-----------|----------|---------|--------|
| PO-C1 | HIGH | Flag sense permís | `activity_writes.py`, `activities.py` | **RESOLT** |
| PO-C2 | HIGH | Revoke `restricted_user` | `max-auth/tokens.py:133-136` | **RESOLT** |
| PO-C3 | MEDIUM | Cache checktoken 60s | `max-api/auth.py` | **RESOLT** |
| PO-C4 | MEDIUM | Validació scope `widgetcli` | `max-api/auth.py:35-37` | **RESOLT** |
| PO-C5 | MEDIUM | Acceptance PRE no complert | checklist §3 | **ACCEPTAT DEFERIT** |
| PO-C6 | MEDIUM | Doc JWT RF-6 | `docs/migrate-apps-dryrun-checklist.md` | **RESOLT** |
| PO-C7 | LOW | `token-bypass` firewall IP | nginx `max-auth.conf:17-27` + `oauth.py:55-58`, `bypass_ip.py` | **RESOLT** |
| PO-C8 | LOW | Delete activitat només owner (sense permís `delete` context) | `activity_writes.py:171-175` | **PENDENT** — fora scope fixes; no bloqueja MVP widget |
| PO-C9 | INFO | RN-11 temps real absent | max-api insert | DEFERIT feature 4/6 |
| PO-C10 | INFO | Timeline `actor ≠ user` bloquejat (MVP) | `people.py` | DEFERIT — documentat impl |
| PO-C11 | INFO | Revoke restricted retorna **401** (`revoke failed`); checklist §2 menciona «204 sense esborrar» | `oauth.py:115-117` | Token **no s'esborra** (RN-14 complert); paritat HTTP menor vs doc ops |

### Tests afegits (evidència)

| Test | Cobertura |
|------|-----------|
| `max-api/tests/test_flag_permissions.py` | RN-16: context obligatori, Manager, permís `flag`, denegació owner sense permís |
| `max-api/tests/test_auth_oauth.py` | RN-1 scope rebutjat; RN-2 cache hit (1 crida HTTP) |
| `max-auth/tests/test_restricted_revoke.py` | RN-14: `delete` no cridat per restricted |
| `max-auth/tests/test_bypass_ip.py` | Parsing IP/CIDR |
| `max-auth/tests/test_token_bypass_endpoint.py` | G-C1: 403 IP no autoritzada; 200 IP permesa |

---

## 4. Cobertura RN / RF (resum)

| Área | Cobertura |
|------|-----------|
| OAuth emissió + check + revoke (RN-13) | OK |
| Service account no revocable (RN-14) | **OK** |
| Scope + cache OAuth (RN-1, RN-2) | **OK** |
| Permisos flag context + Manager (RN-16) | **OK** |
| token-bypass IP (G-C1 / spec §6) | **OK** |
| Doc JWT + checklist PRE (RF-6, RF-7) | **OK** / PRE deferit |
| PRE smoke + Hub 6 tenants | **DEFERIT ops** |
| Delete amb permís context (PO-C8) | Pendent deute |

---

## 5. Recommendation

**APPROVED**

**Motiu:** els fixes bloquejants de l'auditoria anterior (RN-14, RN-16, RN-1, RN-2, G-C1) estan al codi amb tests; la documentació JWT (RF-6) existeix. PRE smoke queda **documentat i diferit** segons patró feature 3 — acceptable per tancar la fase MVP local abacus abans del gate ops.

**Residual no bloquejant per reviewer:** PO-C8 (delete amb permís context), PO-C10 (timeline actor≠user), PO-C11 (HTTP 401 vs 204 en revoke restricted — domini protegit).

---

## 6. Preguntes al humano

*(Cap bloquejant — PRE ja diferit per decisió 2026-06-29.)*

1. Confirmar abans de cutover PRO: executar checklist §3 contra hubpre (ops).
2. PO-C11: cal alinear resposta HTTP de `/revoke` restricted amb legacy (401 actual vs 204 al doc)?

---

## 7. Cambios requeridos

*(Cap — domini bloquejant resolt.)*

Opcional post-`done`:

1. PO-C8: permís `delete` de context a `delete_activity`.
2. Actualitzar checklist §2 si es confirma semàntica HTTP de revoke restricted (401 vs 204).
