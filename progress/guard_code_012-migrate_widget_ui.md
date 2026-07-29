# Guard (code) — feature 12 `migrate_widget_ui`

**Veredicto:** APPROVED

## Resumen

Re-auditoria Modo B tras fixes G-C1/G-C2: validació client 50 MB centralitzada (`assertUploadFileSize`) amb defensa en profunditat als composers i controllers; `maxLength={200}` a cerca activity. OAuth REST via headers `X-Oauth-*`, STOMP sense log JWT per defecte, XSS activity amb allowlist + xat text React alineats amb `guard_spec`. **`./init.sh` verd**, **`npm test` 9/9**, **`npm audit --audit-level=high` → 0 vulnerabilitats**. No hi ha hallazgos CRITICAL/HIGH oberts.

## Hallazgos

| ID | Severidad | OWASP/CWE | Hallazgo | Archivo:línea | Recomendación |
|----|-----------|-----------|----------|---------------|---------------|
| G-C1 | — | A04 | **RESOLT** — Validació `file.size <= 50_000_000` abans d’upload (paritat legacy). Constant compartida + tests unitaris. | `shared/constants/uploads.ts:1-17`, `ChatComposer.tsx:44-53`, `PostComposer.tsx:57-67`, `useChatController.ts:634-635`, `useActivityController.ts:390-391`, `uploads.test.ts` | — |
| G-C2 | — | A03 | **RESOLT** — `maxLength={200}` al camp cerca; valor React escapat, no HTML. | `FeedSearch.tsx:42` | — |
| G-C3 | LOW | A03 | `RichTextEditor.applyLink` crida `createLink` sense validar esquema abans; `sanitizeActivityHtml` elimina `javascript:`/`data:` en publicació i render (`ActivityText`). | `RichTextEditor.tsx:175-181`, `activity-html.ts:49-64` | [INFO] Mitigat per triple capa; opcional: validar URL al diàleg + test unitari (debt F4). |
| G-C4 | LOW | A08 | `MaxClient.downloadMessageFile` injecta token OAuth en `<input hidden>` durant `form.submit()` — paritat legacy `max.client.js`. REST/uploads usen headers. | `max-client.ts:273-289` | [INFO brownfield] Defer refactor descàrrega via `fetch` + blob. |
| G-C5 | INFO | A07/A09 | STOMP `debug` només si `enableAlerts`; `logger.info` connecta URL sense passcode. Hub no passa `enableAlerts`. | `messaging.ts:191,379-382,396` | Mantenir `enableAlerts: false` en builds nginx; smoke manual consola sense JWT (G-S5). |
| G-C6 | INFO | A01 | Token OAuth només en memòria (`settings.oAuthToken`, STOMP `passcode`); mount hub sense atributs DOM permanents. | `mount.tsx`, `messaging.ts:372` | [INFO] Risc residual XSS host page (G-S7); CSP hub-admin fora abast widget. |

## Cobertura vs guard_spec

| Garantía del spec (guard_spec) | Estado en código |
|--------------------------------|------------------|
| OAuth headers `X-Oauth-*` via `MaxClient` (G-S4, RN-1) | [x] `max-client.ts:76-82` — POSTFILE sense token hidden al composer |
| STOMP `passcode=JWT` sense log per defecte (G-S5) | [x] `debug` gated per `enableAlerts` |
| XSS paritat/`{{&text}}` → HTML confiat sanititzat (G-S1) | [x] `ActivityText` + `sanitizeActivityHtml` allowlist; xat text pla React |
| Escapament `displayName`/preview (G-S1) | [x] JSX `{conversation.displayName}`, `{message.displayName}`, `{text}` |
| Cerca no injectada com HTML + maxlength (G-S2) | [x] `FeedSearch.tsx:42` — `maxLength={200}`; valor bound a query API |
| Upload 50 MB client (§9, G-S3) | [x] `assertUploadFileSize` + i18n `upload_file_too_large` + tests |
| No ampliar triple-stache / inventari HTML | [x] N/A React; una sola via `dangerouslySetInnerHTML` documentada |

## Checklist OWASP (widget React)

- [x] **A01 Broken Access Control** — Accions UI delegades a API existent; sense bypass client-only
- [x] **A02 Cryptographic Failures** — JWT STOMP només a `connectHeaders`, no a logs per defecte
- [x] **A03 XSS** — Activity: allowlist + `rel="noopener noreferrer"`; Chat: sense `dangerouslySetInnerHTML` en missatges
- [x] **A04 Insecure Design** — Límit 50 MB client abans de `postFile` (G-C1 resolt)
- [x] **A06 Vulnerable Components** — `npm audit` high/critical: 0
- [x] **A07 Auth failures** — Scope `widgetcli`; token no en CSS/literals de build
- [x] **A08 Integrity** — Composers multipart sense token hidden (REST headers); download legacy documentat (G-C4)
- [x] **A09 Logging** — Sense `console.log` de token/PII al codi font del widget

## Dependencias (npm audit)

```
cd max-platform/packages/max-ui && npm audit --audit-level=high
→ found 0 vulnerabilities
```

## Verificació automàtica

```
cd max-platform/packages/max-ui && npm test
→ Test Files  2 passed (2)
→ Tests       9 passed (9)  — incl. uploads.test.ts (2)

cd maxserver && ./init.sh
→ exit 0 (OK)
```

## Cambios requeridos

Cap bloquejant. Opcional (no impedeix review):

1. **G-C3:** Validació d’esquema URL al diàleg d’enllaç del `RichTextEditor` + test unitari.
2. **G-C5:** Smoke manual M-12 — consola sense JWT en flux STOMP (manual_012).
