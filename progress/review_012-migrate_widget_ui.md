# Review — feature 12 `migrate_widget_ui`

**Veredicto:** APPROVED

**Data:** 2026-07-20

## Precondiciones

| Informe | Estat |
|---------|-------|
| `progress/po_code_012-migrate_widget_ui.md` | APPROVED (re-auditoria post-fixes) |
| `progress/guard_code_012-migrate_widget_ui.md` | APPROVED |
| `progress/a11y_code_012-migrate_widget_ui.md` | APPROVED (deute F4 documentat) |
| `progress/design_audit_012-migrate_widget_ui.md` | Absent — D0 editorial; ui-spec + sign-off humà + a11y_code cobreixen MVP (precedent feature 10) |

## Cobertura del spec

| RF | Estat | Evidència |
|----|-------|-----------|
| RF-A1 | [x] | `ActivityCard.tsx` accions + pin «Fixat»; `toggleFlag()` POST/DELETE `ROUTES.flag` (`useActivityController.ts:424-447`); `canFlagActivity()` (`activity-permissions.ts`) |
| RF-A2 | [x] | `FeedSort.tsx` + `sortBy` recent/likes/flagged |
| RF-A3 | [x] | `PostComposer.tsx` + `loadSubscriptions()`; selector condicionat `writeContexts` |
| RF-A4 | [x] | `FeedSearch.tsx:42` `maxLength={200}`; label sr-only |
| RF-A5 | [x] | `publish()` + `assertUploadFileSize` (`useActivityController.ts:391`, `PostComposer.tsx:60`) |
| RF-A6 | [x] | `LoadNewsBanner.tsx` + i18n `activity_load_news`; `silentRefresh` → `pendingNews`; `loadNewsActivities` prepèn al clic (`useActivityController.ts:225-308`, `ActivityApp.tsx:94-99`) |
| RF-A7 | [x] | `hub-admin/.../max-ui-widget.component.ts` → `MaxUIActivity.mount` + `/maxui/maxuiactivity.min.js` |
| RF-A8 | [x] | Regions, botons semàntics, modals Escape — `a11y_code` APPROVED; polish F4 defer |
| RF-A9 | N/A | Eliminat per decisió humana (acceptable vs spec fase 4) |
| RF-C1 | [x] | `ChatHeader.tsx` |
| RF-C2 | [x] | `ChatListView.tsx` |
| RF-C3 | [x] | Badge unread morat + STOMP |
| RF-C4 | [x] | `messaging.ts` + `useChatController.ts`; modal grup `ConversationSettingsModal.tsx` |
| RF-C5 | [x] | `ChatComposer.tsx` + `assertUploadFileSize` |
| RF-C6 | [x] | `ChatApp.tsx` / `ChatThreadView.tsx` |
| RF-C7 | [x] | i18n `qm_title` sense «Chats» |
| RF-C8 | [x] | Paritat a11y xat — `a11y_code` |
| RF-X1 | [x] | `max-client.ts` ROUTES paritat legacy |
| RF-X2 | [x] | `messaging.test.ts` (7 tests) |
| RF-X3 | [x] | `activity/mount.tsx`, `chat/mount.tsx` settings shim |
| RF-H1/H2 | N/A | Fora widget (host Plone) |

### Fixes recents verificats (PO-C1/C2, G-C1/G-C2)

| Fix | Codi | Test / manual |
|-----|------|---------------|
| Flag activity | `toggleFlag`, `canFlagActivity`, botó flag card | PO re-audit; M-2 manual humà OK |
| LoadNewsBanner | `LoadNewsBanner.tsx`, `aria-live="polite"` | PO re-audit; M-1 banner humà OK |
| Upload 50 MB | `uploads.ts` + composers/controllers | `uploads.test.ts` (2) |
| maxLength cerca | `FeedSearch.tsx:42` | guard G-C2 |

## Criterios de aceptación (CA)

| CA | Estat | Nota |
|----|-------|------|
| CA-1 | [x] | Activity complet (no stub); M-1..M-8 confirmats per humà |
| CA-2 | [x] | Xat + STOMP; M-9..M-16 + C-1..C-12 confirmats per humà |
| CA-3 | [x] | Contracte REST/STOMP inalterat al servidor |
| CA-4 | [x] | `builds/6.0.0/{maxuiactivity,maxuichat}.min.{js,css}` |
| CA-5 | [x] | `MaxUiWidgetComponent` hub-admin |
| CA-6 | [x] | Paquet nou sense combo `maxui.min.js` (legacy ulearnhub roman fins cutover) |
| CA-7 | [x] | `./init.sh` exit 0 |
| CA-8 | [x] | A-W1..A-W16 — checklist humà OK 2026-07-20; deute a11y F4 acceptat |
| CA-9 | N/A | Compartir eliminat (decisió humana) |

## Checkpoints

- C0: [x] Spec-first; RF coberts; RF-A9/Rf-H fora abast documentat
- C1: [x] Arnés + `./init.sh` verd
- C2: [x] Una feature `in_progress`; tests 9/9 verds
- C3: [x] Codi a `max-platform/packages/max-ui`; shared/activity/chat separats
- C4: [x] Vitest + evidència manual (sign-off humà checklist); `manual_012` encara F1 — actualitzar editorialment
- C5: [x] `npm run build` OK; sense regressió ratchet
- P0 po_code: [x] APPROVED
- S0 guard_code: [x] APPROVED
- A0 a11y_code: [x] APPROVED
- D0 design_audit: [ ] Absent — no bloqueja MVP; recomanat lead-designer audit post-close

## Verificació automàtica (2026-07-20)

```bash
cd /Users/pmarinas/Development/Plone/maxserver && ./init.sh
# exit 0

cd max-platform/packages/max-ui && npm run test
# 9 passed (uploads.test.ts 2 + messaging.test.ts 7)

cd max-platform/packages/max-ui && npm run build
# maxuiactivity + maxuichat builds/6.0.0 OK
```

## Manual

- `progress/manual_012-migrate_widget_ui.md` desactualitzat (només F1).
- **Sign-off humà 2026-07-20:** checklist M-1..M-16 + A-W1..A-W16 OK (sessió navegador).
- Seguiment: ampliar manual amb passos reproduïbles abans d’arxivar (PO-C8).

## Cambios requeridos

Cap bloquejant per tancar la feature.

### Seguiment editorial (post-APPROVED)

1. Actualitzar `progress/manual_012-migrate_widget_ui.md` i cos de `progress/impl_012-migrate_widget_ui.md` (F2/F3 complet).
2. Opcional: `progress/design_audit_012-migrate_widget_ui.md` (lead-designer).
3. Opcional F4: polish a11y (focus trap, contrast muted, RF-A9 neteja i18n share).

## Cierre

Després de `product-owner` Modo D → `./scripts/feature-close.sh 12-migrate_widget_ui`.
