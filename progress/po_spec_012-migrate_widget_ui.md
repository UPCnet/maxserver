# Product Owner (spec) — feature 12 `migrate_widget_ui`

**Veredicto:** PASS

## Resumen

El spec és un **reskin brownfield** del widget `max.ui5.js` que preserva explícitament els contractes de domini ja validats (OAuth `widgetcli`, STOMP, REST converses, destacades, subscripcions). No introdueix regles de negoci noves contradictòries amb `DOMAIN.md`; les dependències (features 4–8, 10) i els deferrals (RN-11 STOMP activity, G-6 Manager, Hub `styles`) estan alineats amb §6 i §7 del domini. La única ambigüitat rellevant és el tab **Notícies** (RF-A4), mitigada per G-W1 i estat buit — no bloqueja aprovació del spec.

## Trazabilidad RF → RN

| RF | RN / regla | Estado |
|----|------------|--------|
| RF-A1 | — (navegació UI tabs; sense canvi de domini) | OK |
| RF-A2 | RN-16 (destacada: context + permís `flag`/Manager, fons `#f2f2f2`, `maxui-flagged`); estats Activity §3 (visible/deleted); favorites ≠ flagged (glossari) | OK |
| RF-A3 | RN-3 (`subscribedTo[]`, `GET /people/{username}/subscriptions`; `activitySource` / context write) | OK |
| RF-A4 | — (tab Notícies: filtre UI per tag/context; **sense RN de feed Plone** — veure PO-S1) | OK (provisional MVP) |
| RF-A5 | Flux §5 «Publicar activitat»; RN-27 (adjunts GridFS en POST) | OK |
| RF-A6 | — (cerca/filtres UI; paritat legacy) | OK |
| RF-A7 | RN-16 (`sortBy=flagged` / «Destacades»; ordenació recent/valorada paritat legacy) | OK |
| RF-A8 | RN-1 (OAuth embed hub-admin); RN-11 parcial (timeline REST; STOMP activity defer §NO entra) | OK |
| RF-C1..C3 | — (branding QUICK MESSAGES, layout compacte, badge visual) | OK |
| RF-C4 | — (presència online; **sense RN** — G-W2: ocultar si no hi ha dades) | OK |
| RF-C5 | RN-21 (composer missatge; tag `archive` bloqueig via lògica existent); RN-27/RN-29 (adjunts imatge) | OK |
| RF-C6 | RN-6, RN-7 (STOMP temps real); RN-21 (historial paginat); RN-18 (llista converses) | OK |
| RF-C7 | RN-18..RN-26 (modal grup: rename, add, kick, transfer, leave, delete — **només canvis visuals**) | OK |
| RF-C8 | — (literals UI; no afecta domini) | OK |
| RF-X1 | RN-1, RN-3, RN-16, RN-18..RN-26, RN-27..RN-29 (paths `MaxClient.ROUTES` inalterats) | OK |
| RF-X2 | RN-6 (`login={tenant}:{user}`, `passcode=JWT`); RN-7 (bindings `Receive*` STOMP) | OK |
| RF-X3 | — (compatibilitat opcions jQuery plugin; sense canvi semàntica domini) | OK |

**RN proposades Modo D (post-review):** cap obligatòria — la feature no afegeix regles de negoci noves; només cal actualitzar §7.0.6 (feature 12 al roadmap domini) i, si cal, una nota UI al glossari per «Notícies» com a **filtre de presentació** (no entitat).

## Coherència terminologia i estats

| Àrea | Spec | DOMAIN | Verdict |
|------|------|--------|---------|
| Destacada vs favorit | RF-A2, RF-A7 distingeixen destacar i favorits | Glossari «Activitat destacada» vs `favorites` | OK |
| Conversa tags | RF-C7 paritat modal feature 8 | `group`/`single`/`archive` §3 | OK |
| Subscripcions | RF-A3 «Les meves comunitats» | `users.subscribedTo[]`, RN-3 | OK |
| OAuth | §10, RF-X1/X2; NO entra canvis headers | RN-1, RN-2 | OK |
| STOMP xat | RF-X2, RF-C6; smoke C-1..C-12 | RN-6, RN-7, flux §5 | OK |
| Activity realtime STOMP | NO entra L58 (`topology-reconcile`) | RN-11 parcial §6 | OK |
| Manager converses | Sense canvi flux; paritat feature 8 | G-6 defer §6 | OK |
| Hub `styles` | NO entra L62 | PO-C8 §6 | OK |
| Avatars/adjunts | Dep. feature 7 §8 | RN-27..RN-29, RN-28 GET públic | OK |

## Hallazgos

| ID | Severidad | Hallazgo | Ubicación | Recomendación |
|----|-----------|----------|-----------|---------------|
| PO-S1 | MEDIUM | Tab **Notícies** (RF-A4) no té concepte de domini ni RN; MVP amb `contextTagsFilter` o estat buit és acceptable però **no definit** quin tag/context identifica «notícies» per tenant | RF-A4, G-W1 | Abans `in_progress`: confirmar amb negoci/ops criteri de filtre per `abacus`/`enginyersbcn` o mantenir només placeholder buit al MVP |
| PO-S2 | INFO | Capçalera spec diu `ui-spec.md` **pendent** però el fitxer ja existeix (lead-designer 2026-07-14) | spec L8 vs `specs/migrate_widget_ui/ui-spec.md` | Actualitzar referència a «vinculant» en passada editorial pre-implementació |
| PO-S3 | INFO | Banner «Carrega noves entrades» (§2) depèn de lògica `loadNewsActivities*` legacy; stack nou té delivery STOMP activity pendent (RN-11) | spec §2, NO entra L58 | Smoke: verificar que el banner funciona via REST/polling; no exigir STOMP activity al MVP |
| PO-S4 | INFO | `is_allowed_to_see` (privacitat cross-user, §6 DOMAIN) no esmentat al spec | DOMAIN §6 vs RF-C7 | Acceptable: reskin sense canvi create/join; hereta comportament feature 8 |
| PO-S5 | INFO | DOMAIN §7.0.6 no inclou encara feature 12 al tauler hub/widget | DOMAIN §7.0.6 | Modo D post-review: afegir fila feature 12 |
| PO-S6 | INFO | Indicador «online dot» (RF-C4) sense endpoint de presència al domini | RF-C4, G-W2 | Implementació: respectar G-W2 (ocultar, no simular); RN de presència → feature futura si cal |

## Preguntas al humano (si aplica)

1. **RF-A4 / G-W1:** Al MVP local, el tab «Notícies» ha de mostrar timeline d’un context/tag concret (quin?) o només l’estat buit «No hi ha notícies» fins tenir feed Plone?
2. **PO-S3:** Cal incloure al smoke M-1..M-8 una prova explícita del banner «noves entrades» sense STOMP activity (stack nou), o és suficient paritat visual?

## Cambios requeridos (si aplica)

*(Cap — cap hallazgo HIGH; PO-S1 és clarificació operativa, no contradicció de domini.)*
