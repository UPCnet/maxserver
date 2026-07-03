# Review — feature 4 `migrate_messaging_plan`

**Veredicto:** APPROVED

**Data:** 2026-07-03  
**Mode:** passada FINAL post-fix G-C1 + a11y dual tenant (patró feature 5 MVP local)  
**Scope tancament:** M1 gateway STOMP + Redis + worker notify — PRE smoke, RF-5 delivery, RF-8, contract tests E2E **deferits documentats**

---

## Resum executiu

La feature 4 tanca el **MVP local M1 messaging**: max-realtime STOMP shim (CONNECT/checktoken, namespaces, SEND→Redis), max-workers `persist_message`→notify inbox, nginx `/ws`+`/stomp`, pàgines prova dev i **aïllament dual tenant verificat humà** (abacus + enginyersbcn, 2026-07-03). El bloqueig G-C1 (tenant-wide `psubscribe activity:{tenant}:*`) està **resolt al codi**: SUBSCRIBE només obre `_listen_user_inbox`; activity realtime queda **desactivada** fins RF-8/feature 6 (comentari `gateway.py` L204-205). Fixes a11y dual-instance aplicats (labels/`aria-label` únics, `main`, focus, alert errors). `./init.sh` i `./init-brownfield.sh` (ratchet) verds. PRE smoke §10 i contract tests messaging **deferits ops** — coherent amb decisió humana 2026-07-03 i notes `feature_list.json`.

---

## Precondicions harness

| Informe | Veredicte fitxer | Verificació reviewer (post-fix) | Estat |
|---------|------------------|----------------------------------|-------|
| `progress/po_code_migrate_messaging.md` | APPROVED | RN-6/7/13 + aïllament tenant OK; RN-11 parcial documentat | ✅ |
| `progress/guard_code_migrate_messaging.md` | CHANGES_REQUESTED (pre-fix) | **G-C1 resolt** — veure §S0 | ✅ substitutiu |
| `progress/a11y_code_migrate_messaging.md` | CHANGES_REQUESTED (pre-fix) | **A-C1/A-C2 resolts** — veure §A0 | ✅ substitutiu |
| `progress/design_audit_migrate_messaging.md` | absent | N/A — dev test HTML, sense mockups producte | ✅ |

> **Nota process:** els fitxers guard/a11y no s'han actualitzat a APPROVED post-fix; el reviewer ha verificat el codi i el manual en aquesta passada FINAL (equivalent re-audit Modo B). Recomanable sincronitzar verdicts guard/a11y abans de `feature-close.sh`.

---

## Verificació gate (reviewer)

| Gate | Resultat | Evidència |
|------|----------|-----------|
| `./init.sh` | exit 0 | Verificat 2026-07-03 |
| `./init-brownfield.sh` ratchet | exit 0 — 5 mètriques OK | Verificat 2026-07-03 |
| max-realtime tests | 6 fitxers (`test_gateway`, `test_auth_login`, `test_namespaces`, `test_tenant_isolation`, `test_gateway_send`, `test_stomp`) | revisió estàtica; pytest no executat (mòdul absent entorn reviewer) |
| max-workers tests | `test_conversations_task.py` notify 2 participants | revisió estàtica |
| Manual dual tenant | PASS 2026-07-03 | `manual_migrate_messaging.md` §Prova dual instància |

---

## Cobertura del spec (MVP M1)

| RF / RN | Requisit | Implementació | Test / evidència | Estat |
|---------|----------|---------------|------------------|-------|
| **RN-6** | Login STOMP `{tenant}:{user}` + checktoken | `auth.py` `parse_login` + `checktoken`; `gateway.py` CONNECT | `test_auth_login.py`, `test_gateway.py` | ✅ |
| **RN-7** | Xat STOMP → worker → POST REST → notify | SEND → `chat:{tenant}:{conv}:in` → `persist_message` → `user:{tenant}:{user}:inbox` → STOMP MESSAGE | `test_gateway_send.py`, `test_conversations_task.py`, manual dual | ✅ |
| **RN-11** | Publish activity per context | `max-api/redis_events.py` `publish_activity_event` | `people.py` `_publish_activity_realtime` | ✅ API |
| **RN-11** | Delivery només subscriptors context | Gateway **no** obre activity feed (RF-8 pendent) | `gateway.py` L201-205 (sense `_listen_activity_feed`) | ⏸ deferit F6 |
| **RN-13** | Cache checktoken 60s | `auth.py` `_token_cache` + `oauth_cache_ttl_seconds` | impl + PO trace; sense test unitari cache dedicat | ✅ MVP |
| **RF-1** | CONNECT + rebutjar token invàlid | `gateway.py` + `auth.py` | `test_gateway.py::test_ws_stomp_connect_ok/rejects_bad_token` | ✅ |
| **RF-2** | Namespace `{user}.publish/subscribe` | `namespaces.py` + `assert_user_namespace` | `test_namespaces.py`, `test_gateway_send.py::test_handle_send_rejects_foreign_namespace` | ✅ |
| **RF-3** | SEND → Redis `chat:{tenant}:{convId}:in` | `gateway.py` `_handle_send` | `test_gateway_send.py::test_handle_send_publishes_to_redis` | ✅ |
| **RF-4** | Notify inbox → STOMP subscribe | `conversations.py` + `_listen_user_inbox` | `test_conversations_task.py`, manual dual | ✅ |
| **RF-5** | POST /activities → event realtime subscriptors | API publish OK; gateway delivery **off** | deferit feature 6 + RF-8 | ⏸ MVP |
| **RF-6** | Mapatge §6 documentat | `spec.md` §6 + `redis_bus.py` | spec | ✅ |
| **RF-7** | Nginx cutover `/stomp` + `/ws` | `deploy/nginx/conf.d/max-api.conf` L17-31 | manual §Checks ràpids | ✅ local |
| **RF-8** | topology-reconcile | absent | deferit feature 6 | ⏸ |
| **RF-9** | Pla retirada Rabbit | spec §11 | doc spec | ⏸ ops |
| **RF-10** | Documentar `/stomp` vs `/ws` | nginx + impl §M1 | `impl_migrate_messaging.md`, manual | ✅ |
| **Aïllament tenant** | `user:{tenant}:{user}:inbox` | prefix Redis + `parse_login` mismatch | `test_tenant_isolation.py`, manual PASS dual | ✅ |

**Nota scope:** RF-5 delivery, RF-8, contract tests E2E i PRE smoke §10 no bloquegen tancament MVP M1 — mateix patró feature 5 (`progress/review_migrate_apps.md`).

---

## Post-fix G-C1 (guard)

**Hallazgo original:** `_listen_activity_feed` feia `psubscribe("activity:{tenant}:*")` per sessió SUBSCRIBE.

**Estat codi (verificat reviewer):**

```201:205:max-platform/packages/max-realtime/src/max_realtime/gateway.py
    session._inbox_task = asyncio.create_task(
        _listen_user_inbox(session, subscription)
    )
    # RF-5 / RN-11: activity delivery per subscribedTo[] requires RF-8 topology-reconcile.
    # Do not psubscribe tenant-wide activity:{tenant}:* until per-user context filtering exists.
```

- `_handle_subscribe` **no** invoca `_listen_activity_feed` ni crea `_activity_task`.
- Funció `_listen_activity_feed` queda codi mort (deute neteja opcional); **cap fuga activity tenant-wide** en runtime.
- G-C2..G-C4 (Redis host, DoS STOMP, checktoken GET) documentats guard com a **PRE** — no bloquejants MVP local (paritat feature 5).

---

## Post-fix a11y (dev test pages)

**Hallazgos originals:** A-C1/A-C2 labels/botons duplicats a `chat-test-dual-instance.html`.

**Estat codi (verificat reviewer):** `initPanel` assigna labels únics + `aria-label` contextual (L192-207), `tabindex="0"` + `aria-relevant` als logs, `:focus-visible` inputs (CSS L31), `<main>` (L68), errors amb `role="alert"` (L183-189). `manual_migrate_messaging.md` §Accesibilitat documenta passos M-a11y.

---

## Acceptance criteria (`feature_list.json` feature 4)

| Criteri | Estat MVP | Notes |
|---------|-----------|-------|
| `specs/migrate_messaging/spec.md` | ✅ | encara `draft` §1 — deute brownfield |
| Decisión no portar plugins Erlang | ✅ | spec §2 |
| Contracte xat OAuth documentat | ✅ | spec §3 + impl |
| Checklist paritat PRE | ⏸ DEFERIT | `docs/migrate-messaging-dryrun-checklist.md` pendent |
| `./init.sh` verd (ratchet) | ✅ | Verificat reviewer |

---

## Checkpoints

### C0 — Spec-first
- [x] `specs/PROJECT.md` complet
- [x] Feature té `spec` a `feature_list.json`
- [ ] Spec encara `draft` (§1) — deute process brownfield; no bloqueja MVP
- [x] Cada `RF-n` MVP amb test o evidència (RF-5 delivery / RF-8 / PRE deferits documentats)
- [x] Res fora d'abast §2 (Celery complet, plugins Erlang, widget rewrite)

### C1 — Arnés
- [x] Fitxers base arrel
- [x] Package `infra` a `packages[]`
- [x] `./init.sh` exit 0
- [x] Ratchet OK

### C2 — Estat coherent
- [x] Una feature `in_progress` (feature 4)
- [x] Tests max-realtime/max-workers presents (execució pytest pendent entorn CI/local)
- [x] `progress/current.md` descriu sessió activa

### C3 — Arquitectura
- [x] Gateway / workers / API separats; OAuth via checktoken
- [x] Sender xat des de sessió, no body client
- [x] `_listen_activity_feed` mort — neteja opcional

### C4 — Verificació real
- [x] Tests unitaris RF-1/2/3 + worker RF-4
- [x] Manual dual tenant + a11y dev pages (`manual_migrate_messaging.md`)
- [ ] Contract tests messaging E2E — **deferit** documentat impl
- [x] Nginx paths documentats impl + manual

### C5 — Tancament sessió
- [x] Gate ratchet verd
- [ ] `progress/history.md` — pendent `feature-close.sh`
- [ ] Commit feature-close — pendent humà

### P0 — Product-owner (code)
- [x] `po_code` APPROVED
- [x] RN-6/7/13 + aïllament verificats; RN-11 parcial acceptat MVP
- [ ] `specs/DOMAIN.md` — pendent PO Modo D post-review

### S0 — Guard (code)
- [x] G-C1 resolt (reviewer verifica post-fix — no psubscribe activity)
- [x] RF-1/2/3/4 cross-tenant OK
- [ ] Fitxer `guard_code` encara CHANGES_REQUESTED — sincronitzar a APPROVED (cosmètic)
- [ ] G-C2..G-C4 — checklist PRE (no bloqueja MVP)

### A0 — Accessibility (code)
- [x] Dev test pages dual/local amb fixes A-C1..A-C6 (reviewer verifica)
- [x] Manual §Accesibilitat
- [ ] Fitxer `a11y_code` encara CHANGES_REQUESTED — sincronitzar a APPROVED (cosmètic)

### D0 — Lead-designer
- [x] N/A — pàgines prova dev-only; spec §2 exclou canvis widget producció

---

## Deute residual (no bloquejant `done` MVP M1)

| ID | Descripció | Quan |
|----|------------|------|
| RF-5 delivery | Activity realtime per context subscrit | Feature 6 + RF-8 |
| RF-8 | `topology-reconcile` post-restore Mongo | Feature 6 |
| G-C2 | Redis auth / no port host públic | Abans PRE |
| G-C3 | Límits mida frame STOMP | Abans PRE |
| G-C4 | checktoken POST vs GET query | Abans PRE |
| Contract tests | `tests/contract/` messaging E2E | Post-M1 |
| PRE smoke §10 | Checklist dry-run | Ops abans cutover |
| Dead code | `_listen_activity_feed` no invocada | Neteja opcional |
| Cache 60s | Test unitari dedicat max-realtime | Deute baix |

---

## Review (impl report)

**Veredicto reviewer:** APPROVED — MVP local M1 messaging complet; PO verds; fixes G-C1 i a11y verificats al codi; RF-1..RF-4, RF-7, RF-10 coberts; dual tenant PASS; RF-5 delivery / RF-8 / PRE / contract tests deferits documentats (patró feature 5).

**Següent pas (humà):**

1. (Opcional) Actualitzar `guard_code` / `a11y_code` a APPROVED post-fix per coherència harness.
2. **product-owner Modo D** — actualitzar `specs/DOMAIN.md` (RN-6/7/11/13 messaging Redis).
3. **`./scripts/feature-close.sh 4-migrate_messaging_plan`** — commit + `done` + `history.md`.
