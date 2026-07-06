# Discovery — UI & clients

**Data:** 2026-06-22 · **Mode:** read-only · **Feature:** `discovery_map`

## Resum

| Component | Estat | Stack |
|-----------|-------|-------|
| **max.ui5.js** | **ACTIU** | jQuery plugin, Grunt, Hogan, STOMP (xat) |
| **max.ui.js** | **DEPRECATED** | v4; només dev nginx |
| **ulearnhub** | **ACTIU** | Pyramid + ZODB + AngularJS 1.x admin |
| **hubclient** | **ACTIU** | Python REST client (backend) |
| **ushare** | **ACTIU** | Ionic 7 + Angular 16 + Capacitor 5 |
| **utalk-python-client** | **NO USAT** | Python STOMP per tests/load |

---

## max.ui5.js — widget activity stream

- **Versió:** 5.1.12
- **Bundles:** `maxui.js` (complet), `maxuiactivity.js`, `maxuichat.js`
- **OAuth:** headers `X-Oauth-Token`, `X-Oauth-Username`, `X-Oauth-Scope: widgetcli`
- **Activity stream:** REST (timeline, posts, likes, comentaris, comunitats) — UI en català via `max.literals.js`
- **Xat:** STOMP via WebSocket (`maxTalkURL` → `/ws` → Rabbit :15674)
- **Embedding:** ulearnhub dashboard (`disableConversations: true` per defecte → sense STOMP al panell activitats)

---

## ulearnhub + hubclient

- **Rol:** registre multi-tenant de dominis → MAX + OAuth per domini
- **Login web:** `pyramid_osiris.Connector` → Osiris `/token` → sessió Beaker
- **Serveix:** assets estàtics max.ui5.js (`/maxui/`)
- **API REST:** domains, deployments, users, services, `/info` per clients
- **hubclient:** extensió maxclient amb header `X-Oauth-Domain`

---

## ushare — app mòbil

| Concern | Backend |
|---------|---------|
| Descobriment domini | ulearnhub `/info` |
| OAuth | Osiris `/token` (password grant) |
| Social (activitats, likes, xat) | MAX REST |
| Perfil, agenda, notícies | Plone/uLearn REST |
| Push | MAX `/tokens` (FCM/APNs) |

- **Sense STOMP** — xat via REST polling; push via device tokens
- **Gap contracte:** ushare espera `plone_server_url` de hub `/info`; repo actual pot tenir extensió no versionada

---

## Flux OAuth (tots els clients)

```mermaid
sequenceDiagram
  participant C as Client
  participant M as MAX /info
  participant O as Osiris
  participant A as MAX API

  C->>M: GET /info
  M-->>C: max.oauth_server
  C->>O: POST /token (scope=widgetcli)
  O-->>C: JWT access_token
  C->>A: REST + X-Oauth-* headers
  A->>O: POST /checktoken
  O-->>A: 200 OK
```

---

## Implicacions migració frontend

1. **Contracte estable:** MAX REST + Osiris OAuth — UI substituïble
2. **max.ui5.js:** alt esforç reescriptura (jQuery/Grunt); preservar contractes REST + STOMP xat
3. **ulearnhub:** AngularJS legacy; formalitzar `/info` per ushare abans migració mobile
4. **ushare:** ja modern (Angular 16); risc en auth (password grant → PKCE?) i dual backend MAX+Plone
5. **No migrar max.ui.js** — estandarditzar max.ui5 o successor
