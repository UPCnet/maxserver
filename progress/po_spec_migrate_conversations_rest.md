# Product Owner (spec) — feature 8

**Veredicto:** APPROVED

## Resumen

El spec de paritat REST converses (RF-1..RF-13) és coherent amb `DOMAIN.md` (RN-1, RN-3, RN-7, RN-14/15), usa la terminologia correcta (`talkingIn[]`, tags `group`/`single`/`archive`) i documenta amb precisió les regles legacy de propietari, kick, leave i transicions de grup verificades al codi Pyramid (`conversation.py`, `conversations.py`, `test_conversations.py`). No hi ha contradicció amb RN existents; les regles de xat detallades s'incorporaran a DOMAIN al Modo D post-review.

## Trazabilidad RF → RN

| RF | RN / regla | Estado |
|----|------------|--------|
| RF-1 | RN-3 (`talkingIn[]` com a font de llista subscrita) | OK |
| RF-2 | RN-3; regles create (dedup 1:1, tag `group`, permisos owner) — **noves RN proposades Modo D** | OK (proposada) |
| RF-3 | RN-3; `realDisplayName` 1:1 vs grup — **nova RN proposada** | OK (proposada) |
| RF-4 | — (lectura missatges; paritat legacy) | OK |
| RF-5 | RN-7 (POST missatge REST); tag `single` rejoin — **nova RN proposada** | OK (proposada) |
| RF-6 | Regla owner `_owner` — **nova RN proposada** | OK (proposada) |
| RF-7 | Regla delete owner — **nova RN proposada** | OK (proposada) |
| RF-8 | Transfer ownership + permisos invite/kick/unsubscribe — **nova RN proposada** | OK (proposada) |
| RF-9 | Add participant només grup; límit 200; treu `archive` — **nova RN proposada** | OK (proposada) |
| RF-10 | Leave (`unsubscribe`+self) vs kick (`kick`+not self); owner grup 403 leave; owner kick 1:1 403; `_after_subscription_remove` tags — **nova RN proposada** | OK (proposada) |
| RF-11 | RN-3 (vista subscripció conversa embed); RN-1 (403 scope) | OK |
| RF-12 | RN-3 + RN-7 (sync `talkingIn[].lastMessage` post-escriptura; gap conegut `create_conversation_message`) | OK |
| RF-13 | RN-1 (OAuth contracte v3) | OK |

## Validació regles owner / kick / leave / grup

| Regla | Spec (§3 / RF) | Legacy observat | Coherent DOMAIN |
|-------|----------------|-----------------|-----------------|
| Owner grup no pot marxar sense transferir | RF-10, §3.9 | `test_conversation_owner_cannot_leave_conversation` → 403 (sense permís `unsubscribe`) | Sí (via RN-3 permisos embed) |
| Owner pot transferir; nou owner rep invite/kick, pierde unsubscribe | RF-8, §3.6 | `transferConversationOwnership` + test transfer | Proposada Modo D |
| Owner no pot kick en 1:1 | RF-10, §3.9 | `test_owner_out_user_two_people_conversation` → 403 | Proposada Modo D |
| Kick requereix `kick` i path user ≠ OAuth user | §3.16, RF-10 | ACL `conversation.py` L87-88; `actor_username` des del path URI | Sí (RN-1 auth + permisos embed) |
| Leave self requereix `unsubscribe` | RF-10, §3.9 | ACL L81-82 | Proposada Modo D |
| Tag `single` quan queden 2 participants no-grup | §3.9, RF-10 | `_after_subscription_remove` L190-196 | Proposada Modo D |
| Tag `archive` quan grup queda 1 participant | §3.9, RF-9/10 | `_after_subscription_remove` L198-204 | Proposada Modo D |
| Grup nou: owner rep invite/kick, pierde unsubscribe | §3.2, RF-2 | create conversation legacy | Proposada Modo D |
| POST missatge bloquejat si tag `archive` | RF-5, §3.11 | ACL `add_message` + `'archive' not in tags` | Proposada Modo D |
| Widget URL pública (`/people/{u}/conversations/{id}`) | §3 nota, RF-9/10 | `deprecations.py` + `routes.py` | OK (contracte v3) |

## Hallazgos

| ID | Severidad | Hallazgo | Ubicación | Recomendación |
|----|-----------|----------|-----------|---------------|
| PO-S1 | INFO | `DOMAIN.md` no documenta encara RN específiques de conversa (owner, kick, leave, tags, límit 200) | DOMAIN §4 vs spec §3–4 | Modo D: afegir RN-18..N després de review APPROVED |
| PO-S2 | INFO | Tag `archive` absent del glossari DOMAIN (només `group`, `single` a §2 User) | DOMAIN §2 | Modo D: ampliar glossari tags conversa |
| PO-S3 | INFO | Numeració duplicada secció §3.4 (mapatge permisos després de §3.13) | spec §3.13 / §3.4 | Renumerar a §3.14 en passada editorial (no bloqueja implementació) |
| PO-S4 | INFO | Tests Manager ACL (`add_conversation_for_others`) deferits MVP (G-6) mentre RF-2 menciona excepció Manager | spec G-6, RF-2 | Acceptable MVP; confirmar abans PRE si ops depèn de Manager |
| PO-S5 | INFO | Preguntes obertes G-1 (subset tests delete-user) i G-3 (Redis vs Rabbit post-RF-9) documentades | spec §9 | Resoldre durant implementació / smoke; no contradiuen domini |

## Preguntas al humano (si aplica)

1. **G-1:** El subset MVP (~48 tests, §7) exclou casos «delete user» i `formerly_group displayName`. Cal portar-los abans de PRE o és acceptable post-MVP?
2. **G-6:** Cal suport Manager (`add_conversation_for_others`, kick/leave com Manager) al MVP widget abacus o només paritat usuari normal?

## Cambios requeridos (si aplica)

*(Cap — spec aprovat per coherència de domini.)*
