# Review — feature 5 `migrate_apps_plan`

**Veredicto:** APPROVED

**Data:** 2026-07-02  
**Mode:** passada FINAL post re-audit PO/Guard/A11y  
**Scope tancament:** MVP local abacus complet — PRE ops pendent però documentat (patró feature 3)

---

## Resum executiu

La feature 5 tanca la **fase MVP local abacus**: max-api 0.4.0 + max-auth 0.2.0 + nginx local + widget strangler + contract tests v3 + documentació JWT/rollback. Els fixes bloquejants de la passada anterior (RN-1, RN-2, RN-14, RN-16, G-C1, A11y patch) estan al codi amb **tests unitaris** i **re-auditories PO/Guard/A11y en APPROVED**. `./init.sh` i `./init-brownfield.sh` (ratchet) verds. PRE smoke §9 queda **deferit ops** amb checklist — coherent amb decisió humana 2026-06-29 i `feature_list.json` notes.

---

## Precondicions harness

| Informe | Veredicte | Estat |
|---------|-----------|-------|
| `progress/po_code_migrate_apps.md` | APPROVED (re-audit 2026-07-02) | ✅ |
| `progress/guard_code_migrate_apps.md` | APPROVED | ✅ |
| `progress/a11y_code_migrate_apps.md` | APPROVED | ✅ |
| `progress/design_audit_migrate_apps.md` | N/A — sense mockups UI nova; patch test page | ✅ |

---

## Verificació gate (reviewer)

| Gate | Resultat | Evidència |
|------|----------|-----------|
| `./init.sh` | exit 0 | Verificat 2026-07-02 |
| `./init-brownfield.sh` ratchet | exit 0 — 5 mètriques OK | Verificat 2026-07-02 |
| max-api unit tests | **33 passed** | `packages/max-api` pytest |
| max-auth unit tests | **18 passed** | `packages/max-auth` pytest |
| Contract tests (stack up) | 3 tests `test_phase_c_abacus.py` | manual + CI workflow |

---

## Cobertura del spec

| RF / RN | Requisit | Implementació | Test / evidència | Estat |
|---------|----------|---------------|------------------|-------|
| **RN-1** | Scope `widgetcli` | `max-api/auth.py:35-37` | `test_auth_oauth.py::test_require_oauth_rejects_invalid_scope` | ✅ |
| **RN-2** | Cache checktoken 60s | `auth.py` + `oauth_cache_ttl_seconds` | `test_auth_oauth.py::test_require_oauth_uses_checktoken_cache` | ✅ |
| **RN-14** | Service account no revocable | `max-auth/tokens.py:133-136` | `test_restricted_revoke.py` | ✅ |
| **RN-16** | Flag Manager + permís `flag` + context | `can_flag_activity()` | `test_flag_permissions.py` (4 casos) | ✅ |
| **RN-17** | JWT expiry=0 | max-auth configurable | `test_oauth.py` | ✅ |
| **RF-1** | Manifiesto deploy | docker-compose + README max-platform | manual local §4 checklist | ✅ MVP |
| **RF-2** | Nginx regles §3 | `deploy/nginx/` :8880-8882 | `scripts/smoke-nginx.sh`; PRE deferred | ✅ local |
| **RF-3** | max-auth paridad OAuth | `/token`, `/checktoken`, `/revoke`, bypass | Postman 11/11 + pytest; G-C1 nginx+app | ✅ |
| **RF-4** | hub-api 12 dominis | seed hub-api | `test_phase_b_hub.py` | ✅ codi |
| **RF-5** | Contract tests v3 CI | `tests/contract/v3/` | `.github/workflows/contract-tests.yml` | ✅ |
| **RF-6** | Doc JWT / re-login | `docs/migrate-apps-dryrun-checklist.md` §1 | checklist creat | ✅ |
| **RF-7** | Smoke OAuth+Hub+widget | local abacus verificat | `manual_migrate_apps.md` + checklist §4 | ✅ local |
| **RF-7 PRE** | Smoke §9 hubpre | checklist §3 caselles `[ ]` | ops pendent — **deferit** | ⏸ doc |
| **RF-8** | Rollback | checklist §5 | documentat | ✅ |
| **RF-9** | `./init.sh` ratchet | exit 0 + ratchet OK | init-brownfield.sh | ✅ |
| **§6 token-bypass** | IPs firewalled | nginx `allow/deny` + `TOKEN_BYPASS_ALLOWED_IPS` | `test_token_bypass_endpoint.py`, `test_bypass_ip.py` | ✅ MVP |
| **§9 PRE** | 6 tenants | postponed | checklist §3 | ⏸ ops |

**Nota scope:** RF-7 PRE i acceptance PRE de `feature_list.json` no bloquegen tancament MVP — mateix patró feature 3 (`progress/current.md` §Decisión 2026-06-29). Ops executa checklist §3 abans de cutover PRE.

---

## Acceptance criteria (`feature_list.json` feature 5)

| Criteri | Estat MVP | Notes |
|---------|-----------|-------|
| Smoke OAuth + API + widget **PRE** | ⏸ DEFERIT | Local OK; checklist §3 |
| Hub `/info` PRE 6 tenants | ⏸ DEFERIT | hub-api codi OK |
| Hub `/info` seed PRO 12 dominis | ⚠️ Codi OK | Desplegament PRO pendent ops |
| JWT secret o plan re-login documentado | ✅ | `docs/migrate-apps-dryrun-checklist.md` §1 |
| `./init.sh` verd (ratchet) | ✅ | Verificat reviewer |

**Decisió reviewer:** acceptable tancar fase MVP amb PRE documentat i diferit — notes feature 5 + decisió humana explícita.

---

## Checkpoints

### C0 — Spec-first
- [x] `specs/PROJECT.md` complet
- [x] Feature té `spec` a `feature_list.json`
- [ ] Spec encara `draft` (§1) — deute process brownfield; no bloqueja MVP
- [x] Cada `RF-n` MVP amb test o evidència (PRE deferit documentat)
- [x] Res fora d'abast §2 (WebSocket, Celery, reescritura widget)

### C1 — Arnés
- [x] Fitxers base arrel
- [x] Package `max` a `packages[]`
- [x] `./init.sh` exit 0
- [x] Ratchet OK

### C2 — Estat coherent
- [x] Una feature `in_progress`
- [x] Tests max-api 33, max-auth 18 passed
- [x] `progress/current.md` descriu sessió activa

### C3 — Arquitectura
- [x] max-api / max-auth separats; OAuth via checktoken
- [x] Sense duplicació greu de domini
- [x] Deute ACL descàrrega (G-C4) documentat guard — PRE

### C4 — Verificació real
- [x] Contract tests + Postman
- [x] Manual widget + a11y teclat/SR (`manual_migrate_apps.md` §Accesibilidad)
- [x] Tests unitaris RN-1/2/14/16
- [x] Endpoints documentats impl + Postman

### C5 — Tancament sessió
- [x] Pytest verds paquets auditats
- [ ] `progress/history.md` — pendent `feature-close.sh`
- [ ] Commit feature-close — pendent humà

### P0 — Product-owner (code)
- [x] `po_code` APPROVED

### S0 — Guard (code)
- [x] `guard_code` APPROVED

### A0 — Accessibility (code)
- [x] `a11y_code` APPROVED

### D0 — Lead-designer
- [x] N/A — patch test page; spec §2 exclou reescritura widget

---

## Deute residual (no bloquejant `done` MVP)

| ID | Descripció | Quan |
|----|------------|------|
| PO-C8 | Delete activitat amb permís context | Post-MVP |
| PO-C10 | Timeline `actor ≠ user` | Post-MVP |
| PO-C11 | HTTP 401 vs 204 revoke restricted | Alinear doc ops |
| G-C4–G-C6 | ACL descàrregues, CORS allowlist, rate limit | Abans PRE cutover |
| Avatars | Placeholder SVG | Post-MVP |
| PRE smoke §3 | Checklist hubpre | Ops abans cutover |

---

## Review (impl report)

**Veredicto reviewer:** APPROVED — MVP local abacus complet; precondicions PO/Guard/A11y verdes; fixes crítics amb tests; RF-5/RF-6/RF-8/RF-9 coberts; PRE deferit amb checklist (patró feature 3).

**Següent pas (humà):**

1. **product-owner Modo D** — actualitzar `specs/DOMAIN.md` amb regles noves (RN-1/2/14/16, OAuth bypass).
2. **`./scripts/feature-close.sh 5-migrate_apps_plan`** — commit + `done` + `history.md`.
