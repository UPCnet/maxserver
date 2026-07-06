# Implementació — feature 5 `migrate_apps_plan` (local abacus)

- **Data:** 2026-07-02
- **Estat:** `in_progress` — **lectura + escriptura widget MVP**; tancament feature pendent

## Entregat (max-platform)

### max-api 0.4.0

| Endpoint | Descripció |
|----------|------------|
| `GET /{instance}/people/{user}/timeline` | `limit`, `before`, `after`, `sortBy`, `actor` |
| `POST /{instance}/people/{user}/activities` | Nota JSON **o** multipart file/image |
| `GET /{instance}/activities/{id}/file/download` | Descàrrega fitxer |
| `GET /{instance}/activities/{id}/image/full` | Imatge original (+ base64 header legacy) |
| `GET /{instance}/activities/{id}/image/thumb` | Thumbnail JPEG (+ base64 per widget) |
| `GET/DELETE /{instance}/activities/{id}` | Detall / esborrat (owner) |
| `GET/POST /{instance}/activities/{id}/comments` | Llista / afegir (resposta `inReplyTo` widget) |
| `DELETE .../comments/{comment_id}` | Esborrat comment (actor o owner activitat) |
| `POST /{instance}/activities/{id}/likes` | Like |
| `DELETE .../likes/{username}` | Unlike |
| `POST /{instance}/activities/{id}/favorites` | Favorite |
| `DELETE .../favorites/{username}` | Unfavorite |
| `POST /{instance}/activities/{id}/flag` | Destacar activitat (community manager) |
| `DELETE .../flag` | Desmarcar destacada |
| `GET .../timeline?favorites=true` | Filtro només les marcades com favorites per l'actor |
| `GET .../image/thumb` | Thumbnail JPEG real (+ base64 amb header legacy) |
| **Legacy** | `POST` + header `X-HTTP-Method-Override: DELETE` → DELETE real (widget) |
| **Eliminat** | Query `hashtag` (maxtweety — no es migra) |

### Widget test (`config/widget-test-local.html`)

| Canvi | Detall |
|-------|--------|
| Bundle | `maxuiactivity.min.js` + `maxUIActivity()` (evita DOM trencat de `mainUI.mustache`) |
| Stub | `MaxConversations` noop (bundle activity no el inclou) |
| Shim | `loadMoreActivities` → `loadMoreActivitiesActivity` (bug legacy bindEvents) |
| OAuth form | login LDAP → init widget |
| WebSocket | `maxTalkURL` → `:8765` (max-realtime) |

## Verificació (2026-07-02)

### OAuth + API

| Prova | Resultat |
|-------|----------|
| Password incorrecte | `400 invalid credentials` |
| Password LDAP correcte | `200` + JWT `osiris_abacus.tokens` |
| Postman col·lecció | **11/11 OK** |
| pytest `test_phase_c_abacus.py` | 3 passed (amb MAX_TEST_PASSWORD) |

### Widget timeline (lectura)

| Prova | Resultat |
|-------|----------|
| Login + OAuth | OK |
| Render 20 activitats | OK |
| **Publica** (postbox) | OK — POST note; context opcional amb permís write |
| **Like / comentari / esborrar** | OK — endpoints 0.3.0 |
| **Favorit** (estrella activitat) + filtro | OK — es pot marcar/desmarcar i filtrar per favorites |
| **Destacada** (`flagged`) | OK local, NO PRE — botón "destacada" + fondo gris |
| Avatars | placeholder trencat (SVG — esperat) |
| **Carregar més** | OK — `before=<id>` pagina activitats més antigues |
| **Filtres likes/flagged** | OK — `sortBy=likes|flagged|comments` |
| Icones rares al final | overlay legacy `<i/>` mal tancat — amagat amb CSS test |
| **Desplegable comunitats** | OK — `showSubscriptionList: true` activa selector postbox |
| **Upload file/image** | OK — preview, X cancel·lar, auto-refresh timeline (patch test page) |

## Entregat (maxserver docs)

| Fitxer | Descripció |
|--------|------------|
| `docs/postman/max-abacus-local.postman_collection.json` | Col·lecció Postman OAuth + API |
| `progress/manual_migrate_apps.md` | Checklist manual |
| `progress/current.md` | Estat sessió |

## Diferències PRE vs Local (widget)

**IMPORTANT:** el patch per mostrar botó "destacada" en timeline **només és local** per testing.

| Funcionalitat | Local (test) | PRE/PRO (legacy) |
|---------------|--------------|------------------|
| Filtro favorites | ✅ Funciona | ✅ Funciona (API implementada) |
| Botó "destacada" en timeline | ✅ Per contextos amb permís `flag` | ❌ Només en vista comunitat (comportament legacy) |
| Desplegable comunitats | ✅ Patch test page | ❌ Configuració PRE (mantenir legacy) |

**Motiu:** PRE usa widget original sense patch. El comportament legacy (destacada només en vista comunitat) es manté intencionadament per evitar disrupció.

## Pendent (tancament feature)

- [x] Prova manual widget escriptura completa
- [x] Filtros favorites + flag implementats en max-api
- [x] Method override DELETE per compatibility widget
- [x] **Upload file/image** — max-api 0.4.0; contract test + widget manual OK (preview, auto-refresh, postbox cleanup)
- [x] **Nginx local** — `max-platform/deploy/nginx/` (3 vhosts, regex tenant)
- [x] **Script git check** — `max-platform/scripts/check-packages-git.sh` (pending changes all packages)
- [x] **Fixes críticos audit** — RN-16 flag+Manager, RN-14, RN-1/2, G-C1 bypass IP, A11y, tests unitaris
- [x] **Re-audit PO/Guard/A11y** — APPROVED (2026-07-02)
- [x] **Reviewer** — APPROVED (MVP local abacus)
- [x] **Doc JWT** — `docs/migrate-apps-dryrun-checklist.md` (RF-6)
- [x] **CI contract** — `.github/workflows/contract-tests.yml` (RF-5)
- [ ] **Nginx PRE smoke** — deploy + contract tests contra PRE (**postponed**)
- [ ] Paritat timeline quan actor ≠ user  
- [ ] Avatars (filesystem / GridFS)
- [ ] Deute max.ui5.js: tancar tags `<i></i>` als templates mustache
- [x] reviewer APPROVED + po/guard/a11y → pendent `feature-close.sh`

## Review

**Veredicto reviewer:** APPROVED (2026-07-02) — veure `progress/review_migrate_apps.md`.

**Següent pas:** product-owner Modo D (`specs/DOMAIN.md`) + `./scripts/feature-close.sh 5-migrate_apps_plan` (humà).
