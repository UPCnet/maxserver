# Review — feature 8 `migrate_conversations_rest_plan`

**Veredicto:** APPROVED

**Data:** 2026-07-06  
**Mode:** re-review FINAL post-fix (CHANGES_REQUESTED → fixes aplicats)  
**Scope tancament:** MVP local abacus — manual curl/widget + contract RF-13 **deferit sign-off humà** (patró feature 5 PRE)

---

## Resum executiu

Els bloquejants de la passada anterior estan resolts: **`po_code`** i **`guard_code`** en APPROVED; **6 tests nous** cobreixen RF-8/9/10 (transfer, add participant, kick/leave ACL); **63 pytest max-api** passen (abans 57); `./init.sh` i `./init-brownfield.sh` (ratchet) verds. La implementació REST v3 converses (12 endpoints, mòduls `conversation_subscriptions`, `conversation_permissions`, `conversation_queries`) compleix RF-1..RF-12 amb tests unitaris i desviacions MVP documentades (`is_allowed_to_see`, Manager bypass). Manual M-1..M-14 i contract smoke RF-13 queden checklist pendent humà — acceptable per tancament fase MVP (mateix patró feature 5).

---

## Precondicions harness

| Informe | Veredicte requerit | Estat reviewer | Bloquejant |
|---------|-------------------|----------------|------------|
| `progress/po_spec_migrate_conversations_rest.md` | APPROVED | ✅ APPROVED | — |
| `progress/guard_spec_migrate_conversations_rest.md` | APPROVED | ✅ APPROVED | — |
| `progress/po_code_migrate_conversations_rest.md` | APPROVED | ✅ APPROVED (2026-07-06) | — |
| `progress/guard_code_migrate_conversations_rest.md` | APPROVED | ✅ APPROVED (2026-07-06) | — |
| `progress/a11y_code_*` | N/A | ✅ API sense superfície UI nova (widget inalterat §2 spec) | — |
| `progress/design_audit_*` | N/A | ✅ sense mockups producte | — |
| `progress/impl_migrate_conversations_rest.md` | present | ✅ actualitzat (63 tests, mapatge RF) | — |
| `progress/manual_migrate_conversations_rest.md` | M-1..M-14 | ⏸ checklist sense sign-off humà | No* |

\*Manual curl/widget deferit acceptable per scope MVP (patró feature 5 PRE); no substitueix tests unitaris ja verificats.

---

## Verificació gate (reviewer)

| Gate | Resultat | Evidència |
|------|----------|-----------|
| `./init.sh` | exit 0 | Verificat 2026-07-06 |
| `./init-brownfield.sh` ratchet | exit 0 — 5 mètriques OK | Verificat 2026-07-06 |
| max-api unit tests | **63 passed** | `cd max-platform/packages/max-api && pytest -q` |
| Contract RF-13 | fitxer present; no executat (stack/LDAP) | `max-platform/tests/contract/v3/test_conversations_abacus.py` skipif |
| Manual M-1..M-14 | totes caselles `[ ]` | `progress/manual_migrate_conversations_rest.md` |

---

## Cobertura del spec

| RF | Requisit (breu) | Implementació | Test / evidència | Estat |
|----|-----------------|---------------|------------------|-------|
| **RF-1** | Llista converses | `list_user_conversations`, router GET list | `test_list_conversations_sorted` | ✅ |
| **RF-2** | Crear 1:1/grup + missatge | `create_conversation_with_message` | `test_create_two_person_conversation`, `test_reuse_two_person_conversation`, `test_group_conversation_tags`, validacions 400 | ✅ |
| **RF-3** | Detall getInfo | `serialize_conversation_info` | `test_get_conversation_info_display_name_1to1`, `test_get_conversation_forbidden_non_participant` | ✅ |
| **RF-4** | Historial missatges | `list_conversation_messages` | `test_list_messages_and_remaining_header` | ✅ |
| **RF-5** | POST missatge directe | `post_message_to_conversation` | `test_post_message_updates_talking_in` | ✅ |
| **RF-6** | Rename grup owner | `update_conversation_display_name` | `test_owner_rename_group`, `test_non_owner_cannot_rename` | ✅ |
| **RF-7** | Delete conversa owner | `delete_conversation` | `test_owner_delete_conversation` | ✅ |
| **RF-8** | Transferir propietari | `transfer_conversation_ownership` | `test_transfer_conversation_ownership` (permisos invite/kick/unsubscribe) | ✅ |
| **RF-9** | Afegir participant | `add_participant_to_conversation` | `test_add_participant_to_group`, `test_add_participant_forbidden_on_one_to_one` | ✅ |
| **RF-10** | Leave/kick + tags | `remove_participant_from_conversation` | `test_user_leaves_two_person_conversation_single_tag`, `test_owner_kicks_participant_from_group`, `test_owner_cannot_leave_group_without_transfer`, `test_non_owner_cannot_kick` | ✅ |
| **RF-11** | Subscripció usuari | `get_user_subscription_view` | `test_get_user_conversation_subscription` | ✅ |
| **RF-12** | talkingIn + lastMessage | `sync_talking_in_*` | `test_post_message_updates_talking_in`, `test_sync_talking_in_embed` | ✅ |
| **RF-13** | Contracte CI abacus | `test_conversations_abacus.py` | smoke skipif; execució pendent stack humà | ⏸ doc |

**Gap informatiu (no bloquejant MVP):** RF-9 «200 si ja membre» i RF-10 «owner kick 1:1 → 403» (`test_owner_out_user_two_people_conversation`) sense test dedicat; lògica verificada per `guard_code` (`can_remove_participant` L111-112) i recomanat abans smoke PRE (G-C3).

**Desviacions documentades (impl §Desviacions):** Manager bypass deferit; `is_allowed_to_see` no replicat; alias `/participants` omitit — coherents amb spec G-6 / MVP; auditades a `po_code` + `guard_code` APPROVED.

---

## Acceptance criteria (`feature_list.json` feature 8)

| Criteri | Estat MVP | Notes |
|---------|-----------|-------|
| RF-1..RF-12 amb tests unitaris | ✅ | 63 passed; RF-8/9/10 coberts post-fix |
| RF-13 contract test CI | ⏸ DEFERIT | fitxer OK; execució pendent stack + LDAP |
| Widget modal operativa local | ⏸ DEFERIT | M-13 checklist humà |
| talkingIn/lastMessage coherent | ✅ | RF-12 cobert unit |
| init.sh verd (ratchet) | ✅ | verificat reviewer |

**Decisió reviewer:** acceptable tancar fase MVP amb manual/contract documentat i diferit — patró feature 5.

---

## Checkpoints C0–C5

### C0 — Spec-first

- [x] `specs/PROJECT.md` relleno
- [x] Feature amb `spec` a `feature_list.json` → `specs/migrate_conversations_rest/spec.md`
- [x] `spec_ready` abans implementació
- [x] Cada `RF-n` amb implementació i test (RF-13 contract doc; execució humà)
- [x] Res implementat fora «NO entra»

### C1 — Arnés complet

- [x] Fitxers base arrel
- [x] `docs/architecture.md`, `conventions.md`, `verification.md`
- [x] `package: max` → codi a `max-platform/packages/max-api/`
- [x] `./init.sh` exit 0

### C2 — Estat coherent

- [x] Una feature `in_progress` (feature 8)
- [x] Tests del paquet passen (63/63)
- [x] `progress/current.md` descriu sessió activa

### C3 — Arquitectura

- [x] Lògica domini a writes/subscriptions/permissions; routers primes
- [x] Sense duplicació grossa entre capes
- [x] Sense `console.log` debug ni TODOs huèrfans al diff revisat

### C4 — Verificació real

- [x] Tests max-api passen
- [x] Camí feliç + borde per RF rellevants (subset §7 MVP)
- [x] Feature API: contracte documentat a impl + spec §5
- [ ] Contract smoke executat amb stack — pendent humà (no bloquejant MVP)

### C5 — Tancament sessió

- [x] Ratchet verd (lint_errors=0, coverage no empitjora)
- [ ] `progress/history.md` entrada feature 8 — pendent `feature-close.sh`
- [ ] Commit Conventional — pendent `feature-close.sh`

---

## P0 — Product Owner

**Post-spec (`po_spec`):**
- [x] Coherent amb DOMAIN (RN-1, RN-3, RN-7, RN-14/15)
- [x] Veredicte APPROVED

**Post-implementer (`po_code`):**
- [x] Codi alineat amb regles domini owner/kick/leave/grup
- [x] Desviacions `is_allowed_to_see` / Manager documentades
- [x] Veredicte APPROVED (`progress/po_code_migrate_conversations_rest.md`)

**Post-review (DOMAIN Modo D):**
- [ ] RN conversa (owner, kick, leave, tags) — pendent abans `feature-close.sh`

---

## S0 — Guard

**Post-spec (`guard_spec`):**
- [x] ACL kick/leave/owner documentat
- [x] Veredicte APPROVED

**Post-implementer (`guard_code`):**
- [x] ACL transfer/join/kick/leave/IDOR verificat
- [x] G-C1/G-C2/G-C3 informatius (validació participants, `is_allowed_to_see`, tests opcionals PRE)
- [x] Veredicte APPROVED (`progress/guard_code_migrate_conversations_rest.md`)

---

## A0 / D0

- **A0:** N/A — feature max-api REST; widget no reescrit (spec §2 «NO entra»).
- **D0:** N/A — sense mockups ni UI nova.

---

## Resolució CHANGES_REQUESTED anterior

| Canvi requerit | Estat post-fix |
|----------------|----------------|
| 1. `po_code` APPROVED | ✅ |
| 2. `guard_code` APPROVED | ✅ |
| 3. Tests unitaris RF-8 | ✅ `test_transfer_conversation_ownership` |
| 4. Tests unitaris RF-9 | ✅ `test_add_participant_to_group`, `test_add_participant_forbidden_on_one_to_one` |
| 5. Tests RF-10 recomanats | ✅ kick grup, owner leave 403, non-owner kick; ⏸ kick 1:1 403 test dedicat (INFO) |
| 6. Manual M-1..M-14 | ⏸ deferit humà (no bloquejant MVP) |

---

## Següents passos (post-APPROVED)

1. `./scripts/feature-close.sh 8-migrate_conversations_rest_plan` (després product-owner Modo D → `specs/DOMAIN.md`).
2. Humà: sign-off `manual_migrate_conversations_rest.md` M-1..M-14 + contract RF-13 amb stack abacus.
3. Opcional abans PRE: tests `test_add_existing_participant` (200), `test_owner_out_user_two_people_conversation` (403); G-C1 validació string `participants[]`.

---

## Review (impl report)

- **Veredicte:** APPROVED
- **Data review:** 2026-07-06
