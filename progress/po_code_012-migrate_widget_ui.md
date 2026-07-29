# Product Owner (code) — feature 12 `migrate_widget_ui` (re-auditoria)

**Veredicto:** APPROVED

## Resumen

Re-auditoria Modo C després dels fixes a `max-platform/packages/max-ui`. Els dos bloquejos de la primera passada (**PO-C1** destacar/desmarcar RN-16, **PO-C2** banner «Carrega noves entrades» RF-A6) estan implementats i alineats amb `specs/migrate_widget_ui/spec.md` i paritat legacy. Les correccions de seguretat referenciades (**G-C1** límit 50 MB, **G-C2** `maxLength` cerca) completen el spec §9 sense contradir el domini. Resta de RF activity/xat/transversal continuen coberts; RF-A9 Compartir eliminat per decisió humana (acceptable). **9 tests Vitest + build OK.**

## Cobertura RF → RN (fixes i regressió)

| RF | RN / regla | Implementació | Estat |
|----|------------|---------------|-------|
| **RF-A1** | RN-16 (POST/DELETE flag; permís `flag`; visual destacada) | `toggleFlag()` → `ROUTES.flag` (`useActivityController.ts` L424-447); botó flag `ActivityCard.tsx` L225-248; `canFlagActivity()` paritat `max.uiactivity.js` (`activity-permissions.ts`) | **PASS** (PO-C1 tancat) |
| **RF-A6** | — (banner `loadNewsActivities*`; A-W8 `aria-live`) | `LoadNewsBanner.tsx` + i18n `activity_load_news` «Carrega noves entrades»; `pendingNews`/`loadNewsActivities` (`useActivityController.ts` L154, L225-255, L300-308); banner només `sortBy === 'recent'` (`ActivityApp.tsx` L94-99); polling **no** prepèn (merge amb `'likes'` L248) | **PASS** (PO-C2 tancat) |
| **RF-A4** | — (cerca UI) | `FeedSearch.tsx` L42 `maxLength={200}` | **PASS** (G-C2) |
| **RF-A5** | RN-27 adjunts; spec §9 50 MB client | `MAX_UPLOAD_BYTES = 50_000_000` (`uploads.ts`); `assertUploadFileSize` a `PostComposer`, `useActivityController.publish`, `ChatComposer`, `useChatController` + i18n `upload_file_too_large` | **PASS** (G-C1) |
| **RF-A2** | RN-16 `sortBy=flagged` | `FeedSort.tsx` + `useActivityController` | PASS |
| **RF-A3** | RN-3 subscripcions / `write` | `PostComposer.tsx` + `loadSubscriptions()` | PASS |
| **RF-A7** | RN-1 OAuth embed | hub-admin → `MaxUIActivity.mount` | PASS |
| **RF-A9** | — | Eliminat (decisió humana) | N/A |
| **RF-C1..C7** | RN-6/7, RN-18..RN-26 | chat module (sense canvis en aquesta passada) | PASS |
| **RF-X1..X3** | Contractes REST/STOMP/settings | `max-client.ts`, `messaging.ts`, `mount.tsx` | PASS |

## Verificació dels fixes demanats

| ID | Requisit | Evidència | Verdict |
|----|----------|-----------|---------|
| **PO-C1** | Acció destacar/desmarcar + permisos UI | `canFlagActivity`: permís `flag` per context/subscripció (`writeContexts`); `simulateRole` reader/writer oculta; POST/DELETE flag amb actualització local | **OK** |
| **PO-C2** | Banner explícit, no auto-prepend | `silentRefresh` acumula a `pendingNews`; `loadNewsActivities` prepèn al clic; text ca correcte | **OK** |
| **G-C1** | 50 MB abans d’upload | Constant compartida + tests `uploads.test.ts` (2) | **OK** |
| **G-C2** | Cerca limitada | `maxLength={200}` | **OK** |

## Hallazgos (no bloquejants)

| ID | Severidad | Hallazgo | Ubicación | Nota |
|----|-----------|----------|-----------|------|
| PO-C3 | INFO | RF-A9 Compartir eliminat; literals `activity_share*` residuals a i18n | `shared/i18n/*.json` | Decisió humana documentada; neteja editorial opcional |
| PO-C4 | INFO | Hub no passa `disableConversations: true` | `max-ui-widget.component.ts` | Bundles separats; impacte domini nul |
| PO-C5 | INFO | Visual destacada: pin taronja vs fons `#f2f2f2` legacy | `ActivityApp.css` | RF-A1/ui-spec accepta reskin «Fixat» + indicador |
| PO-C6 | INFO | Composer xat actiu amb tag `archive` (403 API) | `ChatComposer.tsx` | Paritat legacy; millora UX opcional |
| PO-C7 | INFO | Reply xat via REST addicional | `useChatController.ts` | No contradiu RN-7 |
| PO-C8 | INFO | `progress/manual_012-migrate_widget_ui.md` / `impl_012` encara desactualitzats (F1 stub) | `progress/` | Actualitzar abans tancament feature; no afecta codi |
| PO-C9 | INFO | **RN-16 Manager:** UI només mostra flag si permís `flag` a subscripció (com legacy `canFlagActivityActivity`); Manager sense permís embed depèn del servidor (403 si no autoritzat) | `activity-permissions.ts` | Paritat legacy widget; no regressió |

## Trazabilidad RN clau

| RN | Regla | Implementació widget | Estat |
|----|-------|---------------------|-------|
| **RN-16** | Destacar: context + permís `flag`/Manager; POST/DELETE `/activities/{id}/flag` | REST flag + UI condicionada `canFlagActivity`; visual pin «Fixat» | OK |
| **RN-3** | Subscripcions `permissions[]` | `loadSubscriptions` + selector composer | OK |
| **RN-27** | Adjunts GridFS; validació client 50 MB (spec §9) | `assertUploadFileSize` activity + chat | OK |
| **RN-6/7** | STOMP xat | `messaging.ts` (7 tests) | OK |
| **RN-11** | Timeline REST; STOMP activity pendent | Polling 30s + banner manual (adequat stack nou) | OK |

## Verificació automàtica

```bash
cd max-platform/packages/max-ui && npm run test
# 9 passed (uploads.test.ts 2 + messaging.test.ts 7) — 2026-07-20
# build OK (informe implementador)
```

## Cambios requeridos

*(Cap — bloquejos PO-C1/PO-C2 i G-C1/G-C2 resolts.)*

## Seguiment editorial (post-APPROVED, no bloqueja review)

1. Actualitzar `progress/manual_012-migrate_widget_ui.md` i `progress/impl_012-migrate_widget_ui.md` (PO-C8).
2. Opcional: netejar literals `activity_share*` i passar `disableConversations: true` al hub.
