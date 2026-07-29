# Guard (spec) — feature 12 `migrate_widget_ui`

**Veredicto:** PASS

## Resumen

Reskin brownfield del widget `max.ui5.js` sense nous endpoints ni canvis de protocol OAuth/STOMP (RF-X1..X3). El spec inclou §10 de seguretat (tokens, STOMP, uploads, XSS, DOM) i preserva el model d’auth existent (`MaxClient`, scope `widgetcli` RN-1, `checktoken` RN-2). No hi ha hallazgos CRITICAL/HIGH sense mitigació acceptada; el risc principal és regressió XSS en plantilles Mustache noves o refactoritzades (MEDIUM), coherent amb deute legacy `{{&text}}` ja documentat.

## Hallazgos

| ID | Severidad | OWASP | Hallazgo | Ubicación en spec | Recomendación |
|----|-----------|-------|----------|-------------------|---------------|
| G-S1 | MEDIUM | A03 | Plantilles noves/refactor (`activity.mustache`, `conversation.mustache`, `postBox*.mustache`) no tenen inventari explícit de camps amb `{{&…}}` (HTML confiat MAX) vs `{{…}}` escapat; RF-C2 renderitza `lastMessage.content` i `displayName` sense criteri d’escapament | RF-A2, RF-C2, §4 «Integració», §10 XSS | Afegir nota a §10 o RF-C2: «paritat legacy `{{&text}}` només per cos HTML sanititzat MAX; `displayName`, preview i literals d’usuari → `{{field}}` escapat; prohibit ampliar triple-stache» |
| G-S2 | MEDIUM | A03 | RF-A6 cerca sense `maxlength` ni sanitització documentada; el valor filtra DOM via jQuery existent però el nou markup pot introduir bindings nous | RF-A6 | Documentar límit longitud (p.ex. 200 chars, paritat API) i que el text de cerca no s’injecta com HTML (`text()` / valor escapat) |
| G-S3 | MEDIUM | A04 | Uploads (RF-A5, RF-C5): només validació 50 MB al client (§10); sense whitelist MIME/extensió ni verificació que el servidor rebutgi tipus perillosos (RN-27 autoritza, no valida tipus al spec widget) | §10 Uploads, RF-A5, RF-C5 | [INFO brownfield] Mantenir `accept="image/*"` / `file/*` legacy; afegir CA opcional: «no regressió validació mida 50 MB»; tipus MIME servidor → debt max-api si cal |
| G-S4 | MEDIUM | A08 | Formularis multipart legacy amb `<input type="hidden" name="X-Oauth-Token" value="{{auth.token}}">` en plantilles d’activitat/missatge; el reskin de `postBox*.mustache` pot duplicar o exposar el token al DOM | RF-A5, RF-C5, §10 OAuth | §10: «preferir headers `X-Oauth-*` via `MaxClient` (XHR); si es manté multipart legacy, no afegir camps nous amb token; no duplicar token a atributs `data-*`» |
| G-S5 | LOW | A09 | §10 demana no registrar `passcode=JWT` a `info`, però no hi ha CA ni smoke que ho verifiqui; `max.messaging.js` no canvia però debug manual pot activar-se | §10 STOMP, RF-X2 | Afegir nota implementer: no activar `max.logging` debug en builds `dist`; smoke M-12 comprovar absència de JWT a consola en flux xat |
| G-S6 | LOW | A01 | RF-A2 accions (like, favorit, comentar, destacar, esborrar) «segons permisos» sense referència explícita a RN-16 / ACL subscripció — depèn de lògica JS existent | RF-A2 | [INFO] Acceptable MVP: paritat comportament; implementer no ha d’ocultar accions només per CSS sense comprovar permisos JS/API |
| G-S7 | LOW | A08 | Token OAuth en memòria del widget (paritat legacy); embed hub-admin i portals — exposició via XSS de tercers al host page | RF-A8, RF-X3, §2 embed | [INFO brownfield] Fora MVP: CSP al host (hub-admin feature 10 G-3); revocació RN-13 disponible |
| G-S8 | INFO | A05 | nginx `/maxui/` mateix path públic; sense headers de seguretat (CSP, X-Frame-Options) al spec widget | §2 «nginx /maxui/» | Defer ops/PRE (com hub-admin G-6); no bloqueja reskin local |
| G-S9 | INFO | A01 | Tab Notícies (RF-A4) MVP amb placeholder/filtre tag — sense nova API; no augmenta superfície authZ | RF-A4, G-W1 | OK — estat buit sense error JS ja especificat |

## Checklist de diseño

- [x] Modelo de permisos explícito — accions UI delegades a lògica existent + API (RF-A2, RF-C7 RN-18..26 visual only)
- [x] OAuth scope `widgetcli` preservat via `MaxClient` (RF-X1, RN-1)
- [x] Cap token en literals/CSS (§10 OAuth)
- [x] STOMP `passcode=JWT` sense canvi de contracte (RF-X2, RN-6/7)
- [x] Sense injectar HTML des de query params (§10 DOM)
- [x] Hogan/XSS documentat — conservar `{{&text}}` només contingut confiat (§10)
- [x] Uploads: validació mida client 50 MB + autorització servidor (§10, RN-27)
- [x] Sense canvis `MaxClient.ROUTES` ni headers OAuth (RF-X1, §2 NO entra)
- [x] IDs DOM crítics preservats per STOMP/jQuery (R-3, RF-C6)
- [x] Impersonate / `token-bypass` fora d’abast (no mencionat — correcte)
- [ ] Inventari triple-stache en plantilles noves ← G-S1
- [ ] Contracte escapament camps usuari (displayName, preview) ← G-S1
- [ ] CA de seguretat explícit (XSS smoke / no token a consola) ← G-S2, G-S5
- [ ] Política multipart OAuth hidden fields al reskin ← G-S4

## Cobertura vs features dependents

| Garantía backend | Spec widget | Estado |
|------------------|-------------|--------|
| OAuth `widgetcli` + `checktoken` (feature 5, RN-1/2) | RF-X1, §10 — headers només `MaxClient` | OK |
| STOMP CONNECT `login`+`passcode` (feature 4, RN-6) | RF-X2 inalterat | OK |
| REST converses ACL (feature 8, RN-18..26) | RF-C6/C7 visual only; smoke C-1..C-12 | OK |
| GridFS avatars/adjunts (feature 7, RN-27..29) | URLs avatar existents; uploads paritat | OK |
| Hub-admin embed (feature 10) | RF-A8, CA-5 — mateixes opcions `maxUI` | OK |
| Activity STOMP delivery (RN-11 parcial) | Fora abast UI (§2 NO entra) | OK |

## Cobertura vs codi legacy (`src/max.ui5.js`)

| Vector | Legacy | Spec | Estado |
|--------|--------|------|--------|
| OAuth headers XHR | `max.client.js` setRequestHeader | RF-X1 sense canvis | OK |
| STOMP JWT | `max.messaging.js` `passcode: self.token` | RF-X2 inalterat | OK |
| XSS `{{&text}}` | `activity.mustache`, `conversation.mustache`, `message.mustache` | §10 conservar patró | OK (deute conegut) |
| Token hidden multipart | `postBox` / `activity` templates | Reskin RF-A5/C5 — risc G-S4 | Recomanat clarificar |
| Upload 50 MB | `max.ui.js` / `max.uichat.js` alert | §10 paritat | OK |
| `accept="image/*"` / `file/*` | `postBox*.mustache` | RF-A5/C5 paritat funcional | OK |

## Cambios requeridos (no bloquejan PASS — recomanats abans o durant implementació)

1. **§10 / RF-C2:** Inventari explícit d’escapament Mustache per camps nous (displayName, preview, comentaris) — no ampliar `{{&…}}` beyond legacy.
2. **RF-A6:** `maxlength` i regla «cerca no s’injecta com HTML».
3. **§10 OAuth:** Nota multipart — no afegir exposicions token al DOM en el reskin de composers.
4. **CA opcional (o manual_012):** Smoke «consola sense JWT» en flux STOMP + revisió visual que accions destructives respecten respostes 403 API.

## Recomendaciones implementer (Modo B)

- Revisar diff de cada `.mustache` amb grep `{{&` abans de merge; qualsevol `{{&` nou fora de `text` → bloqueig review.
- Tabs (`#maxui-tabs`): només toggle classes/visibilitat; no `innerHTML` amb dades API.
- Cerca/filtres: usar APIs jQuery existents (`text()`, valors escapats) en markup nou.
- No commitar builds amb `max.logging` en nivell debug.
- Smoke M-5/M-12: comprovar 403/401 quan token revocat (RN-13) si el manual ho inclou.
