# Spec — 12-migrate_widget_ui: Reescriptura widget max-ui.js

- **Feature id:** 12
- **Estado del spec:** spec_ready (revisió humana 2026-07-14)
- **Tipo:** feat
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Referència visual:** [`./ui-spec.md`](./ui-spec.md)
- **Discovery UI:** [`../../progress/explore_ui_clients.md`](../../progress/explore_ui_clients.md)
- **Paritat xat (baseline funcional):** [`../../progress/manual_chat_widget_local.md`](../../progress/manual_chat_widget_local.md)
- **Dependències:** features **4** (STOMP), **5** (max-api), **7** (GridFS), **8** (REST converses), **10** (hub-admin embed)

## 1. Contexto y objetivo

El widget **max-ui.js** (`package` `ui`, v5.1.12) és el client embeddable d'activity stream i xat. Avui és **jQuery + Hogan + Grunt + LESS** (~5400 LOC duplicats entre 3 bundles), difícil de mantenir. El **backend ja està migrat** (max-api, max-realtime — features 4–8).

**Objectiu:** reescriptura completa (**estratègia B**) amb stack modern, **mateixa funcionalitat** que el legacy validat (incloent STOMP temps real, bolita unread, modal grup, uploads, etc.), **nou aspecte visual**. No és un simple canvi de CSS.

### Decisions humanes (2026-07-14)

| Tema | Decisió |
|------|---------|
| Estratègia | **B — reescriptura React** (no reskin Mustache) |
| Paquet | **`max-platform/packages/max-ui`** (git independent, com `max-api`) — mòduls `activity/`, `chat/`, `shared/` |
| Bundles build | **2 entry points** dins el mateix paquet: `maxuiactivity` + `maxuichat`. **Eliminar** `maxui.js` combo |
| Tabs Plone | **Fora del widget.** Un block Plone mostra Activity Stream / Comunitats / Notícies; el widget només es carrega al tab «Activity Stream» |
| Filtres timeline | **Mantenir** «Darreres activitats» / «Activitats més valorades» / «Activitats destacades» — **no** són tabs |
| STOMP | **Paritat total** amb `chat-widget-test-local.html` actual (C-1..C-12) |
| Stack frontend | **React 18 + TypeScript + Vite** (alineat Plone 6 Volto; equip sense experiència Vue) |
| Compartir | Fase 4 (RF-A9) al final de la feature |

### Per què React (no Vue 3)

| Factor | React | Vue 3 |
|--------|-------|-------|
| Plone 6 Volto blocks | **Nativa** — mateix ecosistema | Embed extern (mount a div) |
| uLearn HUB (Angular 20) | Mount a `div` (com avui jQuery) | Igual |
| Curva equip | Volto ja és React | Cap experiència al equip |
| Futur block Volto | Reutilitzar components directament | Cal wrapper addicional |

**Conclusió:** React per alineació Volto + un sol equip de manteniment. El HUB **no obliga** Angular al widget — només hosta un `div` i crida `MaxUIActivity.mount()` (com avui amb jQuery, feature 10).

## 2. Alcance

### Entra (MVP)

#### Activity Stream (`maxuiactivity`)

- Feed timeline (`activitySource: timeline`) amb **cards** modernes
- **Composer** amb selector de comunitats (`#maxui-subscriptions` equivalent):
  - Vista principal (timeline global): llista/select de comunitats on publicar
  - Vista comunitat concreta (`readContext` / `writeContexts` del host): **sense** selector — post directe a aquella comunitat
- **Cerca** redondeada + filtre favorits
- **Filtres text** «Darreres activitats» / «Activitats més valorades» / «Activitats destacades» — comportament `activitySortView` legacy
- Banner «Carrega noves entrades»
- Accions: like, favorit, comentar, destacar (RN-16), esborrar; comentaris anidats
- **Compartir** (fase 2 final de feature)

#### Quick Messages / Xat (`maxuichat`)

- **Paritat funcional 100%** amb widget actual validat al navegador (`chat-widget-test-local.html`)
- Capçalera «Missatges ràpids» (QUICK MESSAGES)
- Llista compacta + **badge unread morat** + **bolita/comptador STOMP temps real**
- Vista missatges + historial paginat
- Composer inferior (text + adjunt imatge/fitxer)
- Nou xat (`+`) + participants predictius
- Modal configuració grup (rename, add, kick, transfer, leave, delete) — RN-18..RN-26
- **STOMP** portat a TypeScript: mateix protocol, auth OAuth, esdeveniments `Receive*`

#### Transversal (un sol paquet)

- **Un repo** `max-platform/packages/max-ui/` — codi React compartit (`shared/`) + mòduls `activity/` i `chat/`
- **2 artefactes** Vite (mateix `package.json`, 2 entry points): `maxuiactivity.min.js` + `maxuichat.min.js` + CSS compartit (`maxui.min.css` o chunks)
- API pública: `MaxUIActivity.mount(el, settings)` / `MaxUIChat.mount(el, settings)`
- i18n ca/en/es
- Smoke M-1..M-17 + checklist C-1..C-12 xat
- Hub-admin: `MaxUiWidgetComponent` → `maxuiactivity.min.js` + `MaxUIActivity.mount` (substitueix jQuery `maxUI()`)
- Volto (defer integració block): mateixos components React importables des del paquet (feature futura o sub-fase F3)

### NO entra

- Tabs «Activity Stream | Comunitats | Notícies» **dins el widget** (responsabilitat block Plone)
- Bundle combo `maxui.js`
- Reutilitzar plantilles Hogan legacy (només referència de comportament)
- Canvis API REST (`MaxClient.ROUTES` paths) ni protocol STOMP servidor
- Cutover PRE/PRO nginx prod
- ushare (app mòbil)
- IE11 (suport navegadors moderns: últimes 2 versions Chrome/Firefox/Safari/Edge)

## 3. Requisitos funcionales

### Activity Stream

- **RF-A1** — Timeline global de l'usuari amb cards; accions like, favorit, comentar, destacar (RN-16), esborrar segons permisos; destacades amb indicador visual «Fixat» + fons subtil.
- **RF-A2** — **Filtres d'ordenació** (no tabs): enllaços «Darreres activitats» / «Activitats més valorades» / «Activitats destacades» visibles sota la cerca; canvien `activitySortView` com avui.
- **RF-A3** — **Composer**: layout modern (avatar, textarea, zona adjunts, Cancel·lar + Publicar). Selector comunitats visible quan `writeContexts.length > 1` o vista timeline global; **ocult** quan el host passa `readContext`/`writeContexts` d'una sola comunitat.
- **RF-A4** — **Cerca**: camp arrodonit «Cercar al feed...»; filtres actor/context; favorits via estrella.
- **RF-A5** — Publicar activitat text + imatge/fitxer (paritat upload feature 5/7).
- **RF-A6** — Banner «Carrega noves entrades» quan hi ha activitats noves (lògica `loadNewsActivities*`).
- **RF-A7** — Embed hub-admin: `MaxUiWidgetComponent` usa `maxuiactivity.min.js`; mateixes opcions OAuth (`maxServerURL`, token, username, `disableConversations: true`).
- **RF-A8** — Accesibilitat WCAG 2.2 AA (veure §3.2 i `ui-spec.md` §9).
- **RF-A9** — **Fase 2 (final feature):** acció **Compartir** a cards (copy link activitat o Web Share API si disponible).

### Quick Messages / Xat

- **RF-C1** — Capçalera «Missatges ràpids» + botó `+` nou xat.
- **RF-C2** — Llista compacta: avatar, nom, preview últim missatge, data relativa.
- **RF-C3** — Badge unread **morat** quan `unread_messages > 0`; amagat si zero.
- **RF-C4** — **STOMP temps real** (paritat C-1..C-12):
  - C-1: missatge text arriba sense refrescar
  - C-2: bolita/badge unread a llista
  - C-3/C-3b: enviar text + adjunt només imatge
  - C-4: historial en obrir conversa
  - C-5: crear conversa 1:1 i grup
  - C-6: delete conversa temps real
  - C-7..C-12: modal grup (owner rename, add, kick, transfer, leave, delete)
- **RF-C5** — Composer fixat a la part inferior; suport text + adjunt.
- **RF-C6** — Navegació llista ↔ fil missatges (back + nom + config grup).
- **RF-C7** — Sense literal «Chats»/«Xats» legacy.
- **RF-C8** — Accesibilitat xat (§3.2).

### Contractes API (verificació obligatòria)

- **RF-X1** — Paths REST idèntics a `max.client.js` `ROUTES` (portats a TypeScript `api/routes.ts`).
- **RF-X2** — STOMP: `login={tenant}:{user}`, `passcode=JWT`, bindings i mapatge `ReceiveMessage` / `ReceiveConversation` / `ReceiveDeleteConversation` / `ReceiveRefreshConversation` — **comportament inalterat**.
- **RF-X3** — Opcions `settings` accepten els mateixos camps que `max.uiactivity.js` / `max.uichat.js` `defaults` (shim documentat).

### 3.1 Fora del widget (host Plone)

- **RF-H1** — Block Plone amb tabs «Activity Stream | Les meves comunitats | Notícies»; només monta `maxuiactivity` al tab Activity Stream.
- **RF-H2** — Tabs Comunitats/Notícies: vistes Plone pròpies (fora abast feature 12; documentar integració).

### 3.2 Requisitos de accesibilidad (WCAG 2.2 AA)

| ID | Requisit | RF |
|----|----------|-----|
| A-W1 | `role="region"` + `aria-label` | RF-A8, RF-C8 |
| A-W2 | Filtres ordenació com `<button>` o links amb estat actiu accessible | RF-A2 |
| A-W3 | Composer: labels, upload botó explícit | RF-A3 |
| A-W4 | Cerca amb label/`aria-label` | RF-A4 |
| A-W5 | Accions card `<button>` amb nom + count | RF-A1 |
| A-W6 | Fixat/Oficial amb text visible | RF-A1 |
| A-W7 | QM: `ul`/`li` + fila semàntica | RF-C2 |
| A-W8 | `aria-live="polite"` timeline + unread global | RF-A6, RF-C3 |
| A-W9 | Modals focus trap + Escape | RF-C4 |
| A-W10 | `:focus-visible` visible | transversal |
| A-W11 | Contrast verificat | CA-8 |
| A-W12 | Touch targets ≥24 px | RF-C3 |
| A-W13 | Avatars `alt` correcte | RF-A1, RF-C2 |
| A-W14 | `prefers-reduced-motion` | transversal |
| A-W15 | `lang` al contenidor | transversal |
| A-W16 | Missatges/comentaris: botons semàntics; `scroll-padding` composer fix | RF-C5 |

## 4. Diseño técnico

### Un sol paquet, dos widgets

**Ubicació:** `max-platform/packages/max-ui/` (repo git pyteam/max-ui, com hub-client). Legacy jQuery roman a `maxserver/src/max.ui5.js` fins cutover.

```
max-platform/packages/max-ui/
├── package.json
├── vite.config.ts                 ← multi-entry + proxy dev /dev-auth
├── src/
│   ├── shared/                    # API client, STOMP, i18n, tokens CSS
│   ├── activity/                  # → maxuiactivity.min.js
│   └── chat/                      # → maxuichat.min.js
├── builds/6.0.0/                  # artefactes nginx /{instance}/build/
└── README.md
```

**Avantatges:** un `npm install`, shared real (no duplicar STOMP/API), un sol PR, mateix design system.

### Estratègia B — React + Vite

| Opció | Decisió |
|-------|---------|
| Reskin Hogan | **Rebutjat** |
| Vue 3 | **Rebutjat** — equip sense experiència; Volto és React |
| **React 18 + TS + Vite** | **Triat** |
| Angular (widget) | **Rebutjat** — bundle pesat; hub-admin ja és Angular host |

### Port del codi legacy

| Mòdul legacy | Nou mòdul | Notes |
|--------------|-----------|-------|
| `max.client.js` | `src/shared/api/max-client.ts` | Mateixos ROUTES i headers OAuth |
| `max.messaging.js` | `src/shared/stomp/messaging.ts` | **Port fidel** |
| `max.views.conversationschat.js` | `src/chat/components/*` | Receive*, uploads, modal |
| `max.uiactivity.js` | `src/activity/ActivityApp.tsx` | Timeline, sort, postbox |
| `max.literals.js` | `src/shared/i18n/*.json` | ca/en/es |
| Hogan templates | React components `.tsx` | Eliminar Grunt |

### API embed

```typescript
// Activity — Plone Volto block o HUB dashboard
MaxUIActivity.mount(document.getElementById('max-activity'), {
  maxServerURL, oauthToken, username, domain,
  activitySource: 'timeline',
  readContext, writeContexts,
  language: 'ca',
});

// Chat — columna Plone o pàgina standalone
MaxUIChat.mount(document.getElementById('max-chat'), {
  maxServerURL, maxTalkURL, oauthToken, username, domain,
  language: 'ca',
});
```

**Hub Angular (feature 10):** `MaxUiWidgetComponent` carrega `maxuiactivity.min.js` i crida `MaxUIActivity.mount(hostRef.nativeElement, {...})` — sense jQuery.

**Volto (futur):** block pot fer `import { ActivityApp } from 'max-ui/activity'` o seguir amb mount IIFE segons maduresa del block.

### Entregables (mateix paquet, 2 builds)

| Artefacte | Consumidors |
|-----------|-------------|
| `maxuiactivity.min.js` + CSS | HUB dashboard, Plone block Activity Stream |
| `maxuichat.min.js` + CSS | Plone columna xat, `chat-widget-test-local.html` |
| `maxui-shared.*.js` (opcional chunk) | Cache compartit entre activity+chat si host carrega ambdós |

**Deprecat:** `maxui.min.js`, `maxui.js`, Grunt, Hogan.

### Fases d'implementació

| Fase | Contingut | Gate |
|------|-----------|------|
| **F1** | Scaffold Vite + shared API/STOMP + chat paritat C-1..C-12 | Smoke xat verd |
| **F2** | Activity feed + composer + filtres ordenació | Smoke M-1..M-7 |
| **F3** | Hub-admin embed + nginx paths `/maxui/` | M-8 |
| **F4** | Compartir (RF-A9) + polish a11y | CA complet |

## 5. Criterios de aceptación

- [ ] **CA-1** (RF-A1..A7): Activity amb cards, filtres Darreres/Valorades/Destacades, composer amb selector comunitats — M-1..M-8
- [ ] **CA-2** (RF-C1..C7): Xat paritat funcional — M-9..M-14 + **C-1..C-12 complet**
- [ ] **CA-3** (RF-X1..X3): Paths REST i STOMP inalterats al servidor
- [ ] **CA-4**: Només 2 bundles `builds/6.0.0/{maxuiactivity,maxuichat}.min.js`
- [ ] **CA-5**: Hub-admin usa `maxuiactivity.min.js`
- [ ] **CA-6**: Sense `maxui.min.js` al repo actiu
- [ ] **CA-7**: `./init.sh` verd
- [ ] **CA-8**: A-W1..A-W16 verificats (`manual_012`)
- [ ] **CA-9** (fase 4): Compartir funcional (RF-A9)

## 6. Plan de tests

| Àrea | Automatitzat | Manual |
|------|--------------|--------|
| API client | Vitest unit (mock fetch) | — |
| STOMP parser | Vitest (fixtures legacy) | C-1..C-6 navegador 2 usuaris |
| Activity | Vitest components | M-1..M-8 |
| Chat E2E | Playwright (opcional F1) | M-9..M-14 + C-7..C-12 |
| Contracte | `test_conversations_abacus.py` verd | — |

## 7. Riesgos

| ID | Risc | Mitigació |
|----|------|-----------|
| R-1 | Regressió STOMP en port TS | Port línia a línia `max.messaging.js`; smoke C-1..C-12 obligatori |
| R-2 | Hub-admin depèn `maxUI()` jQuery | `MaxUiWidgetComponent` → `MaxUIActivity.mount` + script 6.0.0 |
| R-3 | Hosts Plone legacy `maxui.min.js` | `MIGRATION.md`; Volto block nou importa React |
| R-6 | React dins Angular hub | **Baix** — patró estàndard mount IIFE (com Stripe, maps) |
| R-4 | Esforç reescriptura > estimació | Fases F1 (xat) → F2 (activity); xat ja validat = referència |
| R-5 | Compartir sense API | Fase 4; copy link client-side com a mínim |

## 8. Smoke manual (M-1..M-16)

**Precondicions:** stack local, tenant `abacus`, `ulearn.user1`/`UUser1`.

### Activity

| ID | Pas | Esperat |
|----|-----|---------|
| M-1 | `widget-test-local.html` | Composer + cerca + **filtres Darreres/Valorades/Destacades** visibles |
| M-2 | Clic «Activitats destacades» | Ordre canvia; destacades primer (RN-16) |
| M-3 | Clic «Activitats més valorades» | Ordre per likes |
| M-4 | Timeline global: selector comunitats al composer | Llista subscripcions; publicar a comunitat triada |
| M-5 | Host amb `readContext` fix | Composer **sense** selector; post a aquella comunitat |
| M-6 | Publicar text + imatge | Card nova al feed |
| M-7 | Cerca + favorits | Filtra resultats |
| M-8 | Hub-admin dashboard | Activity nou disseny via `maxuiactivity` |

### Xat (paritat `chat-widget-test-local.html`)

| ID | Pas | Esperat |
|----|-----|---------|
| M-9 | Obrir chat widget | Capçalera QM; llista compacta |
| M-10 | User3 envia missatge STOMP | Badge morat + missatge sense refresh (C-1, C-2) |
| M-11 | Obrir conversa | Historial + composer baix (C-4) |
| M-12 | Enviar només imatge | 201 + preview (C-3b) |
| M-13 | Crear grup 3+ participants | Conversa nova (C-5) |
| M-14 | Modal owner: rename | Temps real (C-12) |
| M-15 | Delete conversa (altre user) | Desapareix llista (C-6) |
| M-16 | Upload fitxer + descàrrega | Paritat feature 8 |

### Fase 4

| ID | Pas | Esperat |
|----|-----|---------|
| M-17 | Clic Compartir | Copy link o share dialog (RF-A9) |

Documentar a `progress/manual_012-migrate_widget_ui.md`.

## 9. Consideraciones de seguridad

- OAuth: headers `X-Oauth-*` només via client TS (RN-1, RN-2).
- STOMP: JWT com a passcode; no loguejar token.
- XSS: sanititzar HTML activitats (mateixa política que legacy `{{&text}}` zones).
- Uploads: límit 50 MB client + autorització servidor (RN-27).
