# Implementació — Feature 12: migrate_widget_ui (F1)

| Camp | Valor |
|------|-------|
| Data | 2026-07-14 |
| Package | `ui` → **`max-platform/packages/max-ui`** |
| Spec | `specs/migrate_widget_ui/spec.md` |
| Fase | **F1** — scaffold + shared API/STOMP + chat |
| Implementador | agent / sessió 2026-07-14 |
| Proves manuals | [`progress/manual_012-migrate_widget_ui.md`](./manual_012-migrate_widget_ui.md) |

## Resum executiu

S'ha creat el paquet React 18 + TypeScript + Vite **`max-platform/packages/max-ui`** (v6.0.0) amb port fidel de `max.client.js` i `max.messaging.js`, widget **Quick Messages** funcional (llista, fil, composer, STOMP, modal nou xat) i stub `MaxUIActivity.mount` per F2. Build IIFE genera `builds/6.0.0/maxuichat.min.js` + CSS i `maxuiactivity.min.js`. La còpia errònia a `maxserver/src/max-ui.js/` s'ha eliminat.

## Cobertura del spec (F1)

| RF | Requisit (breu) | On està | Com es verifica |
|----|-----------------|---------|-----------------|
| RF-C1 | Capçalera «Missatges ràpids» + botó + | `src/chat/components/ChatHeader.tsx` | build + [M-9](./manual_012-migrate_widget_ui.md#m-9) |
| RF-C2 | Llista compacta avatar/nom/preview/data | `src/chat/components/ChatListView.tsx` | build + [M-9](./manual_012-migrate_widget_ui.md#m-9) |
| RF-C3 | Badge unread morat | `ChatListView.tsx` + `ChatApp.css` (`--max-unread`) | test CSS + [M-10](./manual_012-migrate_widget_ui.md#m-10) |
| RF-C4 | STOMP temps real (bindings) | `src/shared/stomp/messaging.ts`, `useChatController.ts` | vitest pack/unpack + smoke [M-10](./manual_012-migrate_widget_ui.md#m-10) |
| RF-C5 | Composer inferior text + adjunt | `src/chat/components/ChatComposer.tsx` | build + [M-11](./manual_012-migrate_widget_ui.md#m-11) |
| RF-C6 | Navegació llista ↔ fil | `src/chat/ChatApp.tsx`, `ChatThreadView.tsx` | build + [M-11](./manual_012-migrate_widget_ui.md#m-11) |
| RF-C7 | Sense literal «Chats»/«Xats» | `src/shared/i18n/ca.json` (`qm_title`) | i18n + [M-9](./manual_012-migrate_widget_ui.md#m-9) |
| RF-X1 | ROUTES REST idèntics legacy | `src/shared/api/max-client.ts` | vitest + contract tests existents |
| RF-X2 | STOMP pack/unpack/connect | `src/shared/stomp/messaging.ts` | `messaging.test.ts` (7 tests) |
| RF-X3 | Settings mount paritat | `src/chat/mount.tsx` | API `MaxUIChat.mount(el, settings)` |
| RF-A8/C8 | a11y bàsic F1 | `role="region"`, `aria-live`, modal Escape | parcial — audit complet F4 |
| RF-A1..A7 | Activity feed | `src/activity/index.tsx` stub | **defer F2** |
| RF-C4 C-7..C-12 | Modal grup complet | — | **defer F1** (botó config disabled) |

## Canvis al codi

### Fitxers nous

- `max-platform/packages/max-ui/package.json` — deps React 18, Vite 6, @stomp/stompjs, vitest
- `max-platform/packages/max-ui/vite.config.ts` — config compartida IIFE lib + proxy `/dev-auth`
- `max-platform/packages/max-ui/scripts/build.mjs` — dual build chat + activity
- `max-platform/packages/max-ui/tsconfig.json`, `vitest.config.ts`, `index.html`
- `max-platform/packages/max-ui/src/shared/api/max-client.ts` — port ROUTES + GET/POST/POSTFILE
- `max-platform/packages/max-ui/src/shared/stomp/messaging.ts` — port pack/unpack/connect STOMP
- `max-platform/packages/max-ui/src/shared/stomp/messaging.test.ts` — 7 tests pack/unpack
- `max-platform/packages/max-ui/src/shared/styles/tokens.css` — design tokens QM
- `max-platform/packages/max-ui/src/shared/i18n/ca.json` — literals ca (qm_title, etc.)
- `max-platform/packages/max-ui/src/chat/*` — ChatApp, components, hooks, mount global
- `max-platform/packages/max-ui/src/activity/index.tsx` — stub MaxUIActivity.mount
- `max-platform/packages/max-ui/builds/6.0.0/maxuichat.min.js` + `.css` — artefactes build
- `max-platform/packages/max-ui/builds/6.0.0/maxuiactivity.min.js` — stub activity

### Fitxers modificats (max-platform)

- `max-platform/scripts/clone-all.sh` — afegit `max-ui`
- `max-platform/docker-compose.yml` — volum nginx `./packages/max-ui/builds/6.0.0`

### Eliminat

- `maxserver/src/max-ui.js/` — ubicació incorrecta (duplicat)

## UI

- **Entry chat:** `MaxUIChat.mount(el, { maxServerURL, maxTalkURL, oAuthToken, username, domain, language })`
- **Entry activity:** `MaxUIActivity.mount(el, settings)` — placeholder F2
- **Dev:** `npm run dev` → `index.html` amb OAuth + mount
- **Proves manuals:** [`progress/manual_012-migrate_widget_ui.md`](./manual_012-migrate_widget_ui.md)

## Verificació automàtica

```bash
cd max-platform/packages/max-ui
npm install
npm run test    # 7 tests messaging OK
npm run build   # maxuichat.min.js + maxuichat.min.css + maxuiactivity.min.js
npm run dev     # http://localhost:5173 — OAuth via /dev-auth/abacus (proxy → :8080)
```

**Resultat:** 7 tests vitest OK, `tsc --noEmit` OK, build OK (maxuichat.min.js 527 KB, CSS 7.4 KB).

## Desviacions del spec

- **Modal config grup (C-7..C-12):** botó ⚙ present però disabled — defer F1 (especifica usuari).
- **Activity feed complet (RF-A1..A7):** stub placeholder — defer F2.
- **Legacy físic a `legacy/`:** README amb enllaç a `../max.ui5.js` (no còpia ~5400 LOC).
- **i18n en/es:** només `ca.json` en F1 (especifica usuari: ca bàsic).
- **Compartir (RF-A9):** defer F4.

## Notes tècniques

- Build IIFE dual via `scripts/build.mjs` (Vite no suporta multi-entry IIFE amb code-splitting).
- STOMP: `@stomp/stompjs` Client amb mateixos headers/login/passcode que legacy.
- Global `window.MaxUIChat` / `window.MaxUIActivity` per embed nginx/Plone.
- Següent F2: ActivityApp + filtres ordenació; F3: hub-admin embed + nginx `/maxui/`.

## Review

- **Veredicte:** APPROVED — [`progress/review_012-migrate_widget_ui.md`](./review_012-migrate_widget_ui.md)
- **Data review:** 2026-07-20
- **Nota:** Post-review 2026-07-20: flag solo en feed comunidad (permiso `flag` en suscripción); RF-A6 = polling silencioso 30s (sense banner). Upload 50 MB + cerca maxLength 200. Codi a `max-platform/packages/max-ui`.
