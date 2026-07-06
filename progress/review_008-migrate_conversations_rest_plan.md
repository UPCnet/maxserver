# Review — feature 8 `migrate_conversations_rest_plan`

**Veredicto:** APPROVED

**Data:** 2026-07-06  
**Reviewer:** agent (protocol `.cursor/agents/reviewer.md`, mode brownfield)

---

## Resum executiu

Feature 8 compleix el contracte `specs/migrate_conversations_rest/spec.md`: paritat REST converses v3 a **max-api** (RF-1..RF-13), precondicions harness en verd (`po_code`, `guard_code`), PO Modo D aplicat (`specs/DOMAIN.md` RN-18..RN-26), gates `./init.sh` + `./init-brownfield.sh` verds, **64** tests unitaris max-api i **4/4** contract smoke abacus. Manual M-0..M-13 signat; M-14 STOMP parcial (2/3 panells) — no bloqueja tancament MVP (transport cobert per feature 4).

---

## Precondicions harness

| Informe | Veredicte requerit | Estat |
|---------|-------------------|-------|
| `progress/guard_code_migrate_conversations_rest.md` | APPROVED | ✅ APPROVED |
| `progress/po_code_migrate_conversations_rest.md` | APPROVED | ✅ APPROVED |
| `progress/a11y_code_*` | APPROVED si UI | ✅ N/A — package `max` sense superfície UI (`specs/PROJECT.md`); widget no reescrit (spec §2 NO entra) |
| `progress/design_audit_*` | APPROVED si lead-designer + UI | ✅ N/A — sense mockups ni UI nova |
| `progress/po_spec_*` / `progress/guard_spec_*` | APPROVED | ✅ (trazabilidad) |
| `specs/DOMAIN.md` Modo D | RN converses | ✅ RN-18..RN-26 (2026-07-06) |

---

## Verificació gate (reviewer)

| Gate | Resultat | Evidència |
|------|----------|-----------|
| `./init.sh` | exit 0 | Verificat 2026-07-06 |
| `./init-brownfield.sh` ratchet | exit 0 — 5 mètriques OK | Verificat 2026-07-06 |
| max-api unit tests | **64 passed** | `cd max-platform/packages/max-api && pytest -q` |
| Contract RF-13 | **4/4 passed** | `pytest max-platform/tests/contract/v3/test_conversations_abacus.py -v` |
| Manual | M-0..M-13 ✅; M-14 ⚠️ parcial | `progress/manual_migrate_conversations_rest.md` |

---

## Cobertura del spec

| RF | Implementació | Test / evidència | Estat |
|----|---------------|------------------|-------|
| RF-1 | `conversation_queries.list_user_conversations`, router GET list | `test_list_conversations_sorted`; M-1; `test_abacus_list_conversations` | ✅ |
| RF-2 | `create_conversation_with_message` | `test_create_two_person_conversation`, `test_reuse_two_person_conversation`, `test_group_conversation_tags`, validacions 400; M-10, M-11 | ✅ |
| RF-3 | `serialize_conversation_info`, `get_conversation_info` | `test_get_conversation_info_display_name_1to1`, `test_get_conversation_forbidden_non_participant`; M-2; contract get | ✅ |
| RF-4 | `list_conversation_messages` | `test_list_messages_and_remaining_header`; M-4 (curl); contract messages | ✅ |
| RF-5 | `post_message_to_conversation` | `test_post_message_updates_talking_in`; M-5 (curl) | ✅ |
| RF-6 | `update_conversation_display_name` | `test_owner_rename_group`, `test_non_owner_cannot_rename`; M-6 (curl) | ✅ |
| RF-7 | `delete_conversation` | `test_owner_delete_conversation`; M-12 | ✅ |
| RF-8 | `transfer_conversation_ownership` | `test_transfer_conversation_ownership`; M-8 (curl) | ✅ |
| RF-9 | `add_participant_to_conversation` | `test_add_participant_to_group`, `test_add_participant_forbidden_on_one_to_one`; M-7 (curl) | ✅ |
| RF-10 | `remove_participant_from_conversation`, `after_subscription_remove` | `test_user_leaves_two_person_conversation_single_tag`, `test_owner_kicks_participant_from_group`, `test_owner_cannot_leave_group_without_transfer`, `test_non_owner_cannot_kick`; M-8, M-9 (curl) | ✅ |
| RF-11 | `get_user_subscription_view` | `test_get_user_conversation_subscription`; contract subscription | ✅ |
| RF-12 | `sync_talking_in_*`, `create_conversation_message` | `test_post_message_updates_talking_in`, `test_sync_talking_in_embed`, `test_reopen_single_tag_legacy_list_permissions` | ✅ |
| RF-13 | `test_conversations_abacus.py` | 4/4 contract smoke abacus | ✅ |

**Gaps informatius (no bloquejants MVP):**

- RF-9 «200 si ja membre» (`test_add_existing_participant_to_conversation`) — sense test unitari dedicat; lògica al codi.
- RF-10 «owner kick 1:1 → 403» (`test_owner_out_user_two_people_conversation`) — verificat per `can_remove_participant` (`conversation_permissions.py:111-112`, `guard_code` G-C3); sense test unitari dedicat.
- Widget modal W-4..W-10 — operacions REST verificades per curl M-5..M-9; llista widget M-13 PASS (`maxUIChat`).

**Desviacions documentades (spec §9 / impl):** Manager bypass (G-6), `is_allowed_to_see`, alias `/participants`, Rabbit `add_conversation` — coherents amb MVP; auditades a `po_code` + `guard_code` APPROVED.

**NO entra:** res implementat fora scope (STOMP/gateway, push tokens, avatars, adjunts, `/conversations/active`, reescriptura widget).

---

## Checkpoints

### C0 — Spec-first

- [x] `specs/PROJECT.md` relleno
- [x] Feature amb `spec` → `specs/migrate_conversations_rest/spec.md`
- [x] `spec_ready` abans implementació
- [x] Cada RF-n amb implementació + test o evidència manual/contracte
- [x] Res fora «NO entra»

### C1 — Arnés complet

- [x] Fitxers base arrel
- [x] `docs/architecture.md`, `conventions.md`, `verification.md`
- [x] `package: max` → codi a `max-platform/packages/max-api/`
- [x] `./init.sh` exit 0

### C2 — Estat coherent

- [x] Una feature `in_progress` (feature 8)
- [x] Tests del paquet passen (64/64)
- [x] `progress/current.md` descriu sessió activa

### C3 — Arquitectura

- [x] Routers primes; domini a `conversation_writes`, `conversation_subscriptions`, `conversation_permissions`, `conversation_queries`
- [x] Sense duplicació grossa entre capes
- [x] Sense `console.log` debug al diff revisat

### C4 — Verificació real

- [x] Tests max-api passen
- [x] Camí feliç + borde per RF rellevants (subset §7 MVP)
- [x] Contract smoke RF-13 executat (4/4)
- [x] Manual curl M-0..M-12 + widget M-13 documentats

### C5 — Tancament sessió

- [x] Ratchet verd (`lint_errors=0`, mètriques no empitjoren)
- [ ] `progress/history.md` entrada feature 8 — pendent `feature-close.sh`
- [ ] Commit Conventional — pendent `feature-close.sh`

### P0 — Product Owner

- [x] `po_spec` APPROVED
- [x] `po_code` APPROVED
- [x] DOMAIN Modo D — RN-18..RN-26 incorporades

### S0 — Guard

- [x] `guard_spec` APPROVED
- [x] `guard_code` APPROVED (G-C1..G-C3 informatius, no bloquejants)

### A0 / D0

- [x] N/A — API REST; widget inalterat

---

## Cambios requeridos (si aplica)

*(Cap — feature apta per `./scripts/feature-close.sh 8-migrate_conversations_rest_plan`.)*

**Recomanacions post-close (no bloquejants):**

1. Tests unitaris: `test_owner_out_user_two_people_conversation` (403), `test_add_existing_participant` (200).
2. G-C1 guard: validar tipus `str` a `participants[]` abans de lookup Mongo.
3. M-14 STOMP 3/3 panells quan password user4 disponible (ops PRE).

---

## Review (impl report)

- **Veredicte:** APPROVED
- **Data review:** 2026-07-06
- **Informe:** `progress/review_008-migrate_conversations_rest_plan.md`
