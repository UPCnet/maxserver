# Product Owner (Modo D) — feature 5 `migrate_apps_plan`

**Data:** 2026-07-02  
**Acció:** Actualització quirúrgica `specs/DOMAIN.md` post-review APPROVED.

## Resum

Domini actualitzat amb regles **confirmades per implementació** al stack MVP local abacus (max-api 0.4.0 + max-auth 0.2.0 + nginx). No s'han reescrit seccions completes — només matisos i traçabilitat a codi/tests de la feature 5.

## Canvis DOMAIN.md

| Regla | Canvi |
|-------|-------|
| **RN-1** | Scope `widgetcli` obligatori; max-api rebutja abans de checktoken — confirmat MVP |
| **RN-2** | Cache checktoken 60s (legacy Beaker + stack nou TTL configurable) — confirmat MVP |
| **RN-14** | `restricted_user` no revocable; max-auth `revoke_token()` sense delete — confirmat MVP |
| **RN-16** | Matisada: només activitats amb context; permís `flag` a subscripció **o** rol Manager (no «propietari/gestor» genèric) — glossari, §2 Activity i §3 estats alineats |
| **G-C1** | Nova entrada §4: `/token-bypass` firewalled per IP (nginx + `TOKEN_BYPASS_ALLOWED_IPS`) — validat MVP |
| **PRE smoke** | §7.0: deferit ops; referència `docs/migrate-apps-dryrun-checklist.md` §3 |

## Historial

Entrada afegida a §8 Historial de domini (2026-07-02, `migrate_apps_plan`).

## Següent pas

Feature-close: `./scripts/feature-close.sh 5-migrate_apps_plan` (humà).
