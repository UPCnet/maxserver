# UI Spec — migrate_widget_ui (max-ui.js v6 React)

> **Un sol paquet** `max-platform/packages/max-ui` — mòduls `activity/`, `chat/`, `shared/`.
> **Stack:** React 18 + TypeScript + Vite (alineat Plone 6 Volto).
> **Revisió humana 2026-07-14:** tabs Plone fora del widget; filtres ordenació dins activity; STOMP paritat total.
> **Paquet:** `ui` (codi a `max-platform/packages/max-ui`, com `max-api`)

- **Spec funcional:** [`./spec.md`](./spec.md)
- **JSON:** [`./ui-spec.json`](./ui-spec.json)
- **Design system:** [`../ui-DESIGN-SYSTEM.md`](../ui-DESIGN-SYSTEM.md)

## 1. Mapa de pantallas

| # | Pantalla | Bundle | Component React | Mockup |
|---|----------|--------|-----------------|--------|
| 1 | Activity Stream | `maxuiactivity` (entry `src/activity/`) | `ActivityApp.tsx` | Captura 14.22.05 |
| 2 | QM llista | `maxuichat` (entry `src/chat/`) | `ChatApp.tsx` | Captura 14.01.18 |
| 3 | QM missatges | `maxuichat` | `ChatThread.tsx` | *Tokens nous; lògica legacy* |
| 4 | Modal nou xat | `maxuichat` | `NewChatModal.tsx` | Flux `+` |
| 5 | Modal config grup | `maxuichat` | `ChatSettingsModal.tsx` | Paritat feature 8 |

### Fora del widget (host Plone — RF-H1)

```
┌─────────────────────────────────────────────────────────┐
│  [● Activity Stream]  [ Comunitats ]  [ Notícies ]      │  ← Block Plone (tabs)
├─────────────────────────────────────────────────────────┤
│  ┌───────────────────────────────────────────────────┐  │
│  │         MaxUIActivity.mount()                     │  │  ← Només tab Activity Stream
│  └───────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

Tabs Comunitats/Notícies → vistes Plone natives (no aquest widget).

---

## 2. Activity Stream — jerarquia

```
#maxui-container[role="region"]
└── .maxui-activity-app
    ├── PostComposer.tsx
    │   ├── Avatar
    │   ├── textarea (placeholder)
    │   ├── UploadZone (dashed)
    │   ├── CommunitySelect.tsx     ← visible si timeline global / múltiples writeContexts
    │   └── actions: Cancel·lar | Publicar
    ├── SearchBar.tsx
    │   ├── input search pill
    │   └── FavoritesFilter (estrella)
    ├── ActivitySortFilters.tsx     ← MANTENIR (no tabs!)
    │   ├── «Darreres activitats» (actiu per defecte)
    │   ├── «Activitats més valorades»
    │   └── «Activitats destacades»
    ├── LoadNewsBanner.tsx          ← «Carrega noves entrades»
    └── ActivityFeed.tsx
        └── ActivityCard.tsx (×N)
            ├── PinnedRibbon (si flagged)
            ├── CardHeader (avatar, name, official badge, meta)
            ├── CardBody + media
            ├── CardTags (opcional)
            └── CardActions (like, comments, share*, favorite, flag, delete)
```

**Nota mockup 14.22.05:** el disseny mostra composer → cerca → cards. Els **filtres Darreres/Valorades/Destacades** no apareixen al mockup però **han d'implementar-se** sota la cerca (RF-A2).

---

## 3. Quick Messages — jerarquia

```
#maxui-container[role="region"]
└── .maxui-chat-app
    ├── ChatListView.tsx (default)
    │   ├── ChatHeader (Missatges ràpids + botó +)
    │   └── ul.chat-list
    │       └── ChatListItem.tsx (×N)
    │           ├── avatar (+ online dot si dades)
    │           ├── name + preview
    │           └── badge unread morat (STOMP)
    ├── ChatThreadView.tsx
    │   ├── ThreadHeader (back, name, config)
    │   ├── MessageList.tsx
    │   └── ChatComposer.tsx (fixat baix)
    ├── NewChatModal.tsx
    └── ChatSettingsModal.tsx
```

**STOMP (obligatori):** badge unread, missatges temps real, sync llista — paritat `chat-widget-test-local.html`.

---

## 4. Design tokens

Veure [`../ui-DESIGN-SYSTEM.md`](../ui-DESIGN-SYSTEM.md). Implementació com **CSS variables** (`--max-primary`, etc.); compartides via `src/shared/styles/tokens.css`.

| Token | Valor | Ús |
|-------|-------|-----|
| `--max-primary` | `#5E4AE3` | CTA, badge unread |
| `--max-surface-page` | `#F4F5F7` | Fons embed |
| `--max-surface-card` | `#FFFFFF` | Cards, composer |
| `--max-radius-lg` | `16px` | Composer, cards |
| `--max-radius-pill` | `999px` | Cerca |
| `--max-unread` | `#5E4AE3` | Badge QM |

---

## 5. Components clau

### 5.1 PostComposer

| Estat | UI |
|-------|-----|
| Timeline global | Selector comunitats visible (`CommunitySelect`) |
| `readContext` fix | Selector **ocult**; post a comunitat del host |
| Empty | Publicar disabled |
| With content/file | Publicar actiu |
| Error | `aria-invalid` + missatge |

Mockup: avatar RV, placeholder, dropzone dashed, Cancel·lar + Publicar (paper plane icon).

### 5.2 ActivitySortFilters

**No confondre amb tabs Plone.**

| Filtre | Literal CA (legacy) | Classe actiu |
|--------|---------------------|--------------|
| Recent | `recent_activity` | `.sort--active` |
| Valorades | `valued_activity` | |
| Destacades | `flagged_activity` | |

Visual: text links separats per `/` (legacy) o pills subtils moderns — **funcionalitat idèntica**.

### 5.3 ActivityCard

Com mockup: ribbon Fixat, badge Oficial, accions footer (like, comments, share al final fase 4).

### 5.4 ChatListItem

Llista compacta QM; badge morat; **sense chevron**; click obre thread.

### 5.5 ChatComposer

Fixat bottom; `scroll-padding-bottom` al MessageList (2.4.11).

---

## 6. Mapeo legacy → nou

| Legacy (`max.ui5.js`) | Nou (`max-ui.js`) | Canvi |
|------------------------|-------------------|-------|
| Hogan `*.mustache` | React `.tsx` | Eliminat |
| jQuery plugin `maxUI()` | `MaxUIActivity.mount()` | API nova |
| `maxui.js` combo | *eliminat* | 2 entry builds |
| `#maxui-activity-sort` | `ActivitySortFilters.tsx` | **Mantenir** |
| `.maxui-shell-header` tabs | *eliminat del widget* | Plone block |
| `max.messaging.js` | `src/shared/stomp/messaging.ts` | Port fidel |
| `max.client.js` | `src/shared/api/max-client.ts` | Port fidel |

**Ubicació:** `max-platform/packages/max-ui` (repo git pyteam/max-ui). Legacy jQuery roman a `maxserver/src/max.ui5.js` fins cutover.

---

## 7. i18n

Fitxers `src/shared/i18n/{ca,en,es}.json`. Claus noves + legacy (`recent_activity`, `valued_activity`, `flagged_activity`, `qm_title`, etc.).

---

## 8. Accesibilidad (A-W1..A-W16)

Veure `spec.md` §3.2. A-W2 cobreix **filtres ordenació**, no tabs (tabs fora del widget).

---

## 9. Preguntas resueltas

| Pregunta | Resolució |
|----------|-----------|
| Nom del paquet? | **`max-ui.js`** (com `max-api`, `max-auth`) |
| Tabs al widget? | **No** — block Plone (RF-H1) |
| Filtres Darreres/Valorades/Destacades? | **Sí** — dins activity (RF-A2) |
| Mustache? | **No** — React components |
| STOMP? | **Paritat total** — port TS |
| maxui.js combo? | **Eliminat** |
| Compartir? | Fase 4 (RF-A9) |
| Framework? | **React 18** (Volto Plone 6 + embed HUB) |
| Paquets? | **Un sol** `max-platform/packages/max-ui`; legacy `maxserver/src/max.ui5.js` en quarantena |

## 10. Referencias

- Legacy codi: `maxserver/src/max.ui5.js` (jQuery, quarantena)
- Codi nou: `max-platform/packages/max-ui`
- Smoke xat: `progress/manual_chat_widget_local.md`
- Test page: `max-platform/config/chat-widget-test-local.html`
