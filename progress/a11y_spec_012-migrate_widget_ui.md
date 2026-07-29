# Accessibility (spec) — feature 12 `migrate_widget_ui`

**Veredicto:** FAIL

**Data:** 2026-07-14  
**Scope:** `specs/migrate_widget_ui/spec.md` + `specs/migrate_widget_ui/ui-spec.md` (+ `ui-spec.json` a11yNotes)  
**WCAG:** 2.2 nivell AA · UNE-EN 301549  
**Mode:** auditoria de disseny (Modo A) — pre-implementació  
**Package:** `ui` (`src/max.ui5.js`)

## Resumen

La **ui-spec** aporta una base a11y notable (§9 A-W1..A-W15, estats `focus-visible`, tokens de contrast al design system), però el **spec funcional** encara tracta la referència visual com a «pendent», no vincula els A-W com a RF verificables i deixa fora superfícies in-scope (vista missatges, modal configuració, comentaris, banner «Carrega noves entrades»). Hi ha **incoherències de disseny** (badge unread 20 px vs 2.5.8, `aria-live` timeline vs comptador global, tabs com `<a>` sense patró APG complet) i **forats SERIOUS** (presència només per color, composer fixat sense 2.4.11, modals sense trap documentat). Cal actualitzar ambdós specs abans que la implementació pugui verificar-se contra WCAG 2.2 AA.

---

## Hallazgos

| ID | Severidad | WCAG | Hallazgo | Ubicación en spec | Recomendación (patró APG / A11Y-PATTERNS) |
|----|-----------|------|----------|-------------------|-------------------------------------------|
| A-S1 | **SERIOUS** | 2.5.8 | Badge unread definit com a «Circle **20px min**» — per sota del mínim 24×24 px | `ui-spec.md` §5.5, §5.7 | Augmentar hit area del badge a ≥24 px (padding invisible o `min-width/min-height: 24px`) sense canviar visual del cercle; documentar a A-W12 |
| A-S2 | **SERIOUS** | 4.1.2, 2.1.1 | Patró tabs incomplet: jerarquia usa `a.maxui-tab` (§2) però A-W2 només llista `role="tablist"`/`tab`/`tabpanel` sense `aria-controls`, `id` de panells, navegació **fletxes** ni decisió `<button>` vs `<a>` | `ui-spec.md` §2, §5.4, A-W2; `spec.md` RF-A1 | APG Tabs: `button role="tab"` preferit; `aria-controls` + `aria-labelledby`; `tabindex="-1"` en inactius; teclat Left/Right/Home/End; panell amb `tabindex="0"` si scroll intern |
| A-S3 | **SERIOUS** | 2.1.2, 4.1.2 | Modal configuració conversa (RF-C7) i overlays legacy (comentaris, esborrar, participants) **fora** de A-W9 (només «nou xat»); sense focus trap, Escape, `aria-modal`, retorn de focus | `spec.md` RF-C7; `ui-spec.md` §1 pantalla 3, §10 «fora mockup» | `modal-focus-trap` (A11Y-PATTERNS); exigir mateix patró per **tots** els overlays in-scope, no només `.maxui-qm-new` |
| A-S4 | **SERIOUS** | 2.4.11 | Composer xat **fixat a la part inferior** (RF-C5) sense requisit `scroll-margin` / verificació que el focus en missatges/historial no quedi ocult sota el composer o capçalera sticky | `spec.md` RF-C5; `ui-spec.md` §4.2 (sense nota focus) | Documentar `scroll-padding-bottom` al contenidor de missatges; prova teclat: focus últim missatge visible per sobre del composer |
| A-S5 | **SERIOUS** | 1.4.1 | Indicador **online** (dot verd) sense alternativa textual; estat «liked»/«favorited» a §7.2 depèn principalment de color/icona | `ui-spec.md` §5.5, §5.7, §7.2, §7.4; `spec.md` RF-C4 | Text o `aria-label` al costat del dot («En línia» / «Fora de línia»); like/favorit amb nom accessible + text/count (complementar A-W5) |
| A-S6 | **SERIOUS** | 3.2.2 | Canvi de tab (RF-A1..A4) altera context del feed sense documentar avís ni patró «no canvi automàtic de focus»; selector comunitat dins tab pot canviar timeline | `spec.md` RF-A1, RF-A3; `ui-spec.md` §5.4 | Al canviar tab: mantenir focus al tab activat; `aria-live="polite"` a la regió timeline per canvis de contingut; no submit automàtic en `#maxui-subscriptions` |
| A-S7 | **MODERATE** | 2.1.1 | Tabs amb scroll horitzontal `<480px` (§4.3) sense `tabindex="0"` al contenidor scrollable | `ui-spec.md` §4.3 | Contenidor `.maxui-tab-nav` amb `overflow-x: auto` + `tabindex="0"` i fletxes de scroll accessibles (mandatory rules §2.1) |
| A-S8 | **MODERATE** | 3.3.2, 4.1.2 | `#maxui-subscriptions` (select comunitat) i filtres `filters.mustache` (RF-A6) sense `<label>` / `aria-label` documentats | `spec.md` RF-A3, RF-A6; `ui-spec.md` §5.2 | `form-labels`: label visible o `.sr-only` + `for`; filtres actor/context amb noms accessibles |
| A-S9 | **MODERATE** | 4.1.3 | Desalineació `aria-live`: CA-8 exigeix `aria-live` **timeline**; A-W8 només comptador unread **global**; banner «Carrega noves entrades» sense patró de botó + anunci | `spec.md` CA-8, RF-A2; `ui-spec.md` A-W8 | Regió `#maxui-timeline` o `#timeline-status` amb `aria-live="polite"`; banner com `<button>` amb nom («Carregar noves entrades») + actualització live al prepend |
| A-S10 | **MODERATE** | 4.1.2 | Llista QM: A-W7 proposa `ul`/`li` **o** `role="listbox"` — són patrons incompatibles (listbox exigeix fletxes, selecció diferent); fila clickable sense especificar `<button>`/`<a>` | `ui-spec.md` A-W7, §5.5 | Preferir `ul` > `li` > `button` o enllaç amb `aria-label` complet; si listbox, documentar teclat APG Listbox; no barrejar «click a tota la fila» amb `div` |
| A-S11 | **MODERATE** | 2.5.7 | Zona upload «dropzone» (§5.2) pot implicar drag obligatori; A-W3 exigeix `button` però no alternativa explícita a drag-and-drop | `ui-spec.md` §5.2, A-W3 | Botó «Afegir arxiu o imatge» visible (activa `#maxui-file`/`#maxui-img`); drag opcional; documentar a RF-A5 |
| A-S12 | **MODERATE** | 1.4.3 | Contrast de text **muted** (`@ds-color-text-muted` `#8B93A1` a 12–13px sobre blanc/card) no verificat explícitament; A-W11 cobreix parcialment badge/tab/pinned | `ui-spec-DESIGN-SYSTEM.md` Typography; A-W11 | Afegir taula de ratios verificats (muted meta QM, placeholder, tab inactiu); corregir token si <4.5:1 |
| A-S13 | **MODERATE** | 3.3.1, 4.1.2 | Estat error composer (§7.3): `aria-invalid` sense `aria-describedby` cap a `.maxui-error-box` | `ui-spec.md` §7.3 | `error-handling`: `aria-describedby="composer-error-id"` + missatge amb `role="alert"` |
| A-S14 | **MODERATE** | 4.1.2 | Superfícies in-scope sense nota a11y: vista missatges (`message.mustache`), comentaris (`comment.mustache`), popover esborrar, configuració grup | `ui-spec.md` §1.3, §10 | Estendre §9 amb A-W16..n: missatges (ordre lectura), comentaris (botó esborrar semàntic — deute feature 5), focus en fil de xat |
| A-S15 | **MODERATE** | 4.1.2 | Acció **Compartir** (§5.1) marcada «NOU — architect defineix RF» sense nom accessible ni RF al `spec.md` | `ui-spec.md` §5.1; absència a `spec.md` RF | RF nou o eliminar del MVP; si entra: `<button>` amb label `share_action` + teclat |
| A-S16 | **MODERATE** | 4.1.2 | `spec.md` no vincula A-W1..A-W15 com a requisits de disseny; §4 encara diu `ui-spec.md` **pendent** tot i existir | `spec.md` L8, L148–158, CA-8 | Sincronitzar estat; afegir § «Requisitos accesibilidad» amb referència creuada A-W ↔ RF; CA-8 amb llista verificable (no només «3 millores») |
| A-S17 | **MINOR** | 2.4.6 | Jerarquia headings: `h1` shell activity + `h2` QM quan `maxui.js` combinat — ordre sense documentar | `ui-spec.md` §2 | Un sol `h1` per vista visible; QM com a `section` amb `h2`; evitar salts H1→H3 |
| A-S18 | **MINOR** | 3.1.1 | A-W15: `lang="ca"` a `#maxui-container` **o** host — embed Hub/Plone pot deixar idioma incorrecte al widget | `ui-spec.md` A-W15 | Exigir `lang` al contenidor widget segons `language` option del plugin; sincronitzar amb host si iframe |
| A-S19 | **MINOR** | — | A-W12 referencia «RF-A8 hub admin» (embed) en lloc de criteri 2.5.8 / smoke M-8 | `ui-spec.md` A-W12 | Corregir referència; llistar components amb target ≥24 px (tabs, accions card, favorits, back xat) |
| A-S20 | **INFO** | 2.4.1 | Skip link: N/A raonable en widget embed petit dins dashboard; acceptable si landmark `main`/`region` (A-W1) és clar | A-W1 | `[INFO]` Skip link no requerit si el host proporciona navegació global; documentar dependència del shell Hub (feature 10) |

---

## Checklist de diseño (mandatory rules)

| # | Criteri | Estat | Raó |
|---|---------|-------|-----|
| 1 | Semàntica (`main`/`region`, `nav`, `button`) | ⚠️ Parcial | A-W1, A-W3, A-W5 documentats; QM fila i tabs encara ambigus (§2 `a` vs button) |
| 2 | Headings jeràrquics (H1→H2…) | ⚠️ Parcial | `h1`/`h2` definits; combo `maxui.js` sense regla |
| 3 | Cada `<input>`/`<textarea>` amb label | ⚠️ Parcial | Composer i cerca (A-W3, A-W4); falten select comunitat i filtres |
| 4 | `alt` / noms icones interactives | ✅ | A-W5, A-W13, A-W9 |
| 5 | Teclat complet + scroll intern `tabindex="0"` | ❌ | Tabs scroll horitzontal sense requisit; tablist APG incomplet |
| 6 | Focus visible i no ocult (2.4.11) | ⚠️ Parcial | A-W10 + tokens DS; composer fixat RF-C5 sense mitigació |
| 7 | Contrast 4.5:1 / 3:1 UI | ⚠️ Parcial | A-W11 parcial; muted text no verificat |
| 8 | Target size ≥24×24 px | ❌ | Badge 20 px explícit; accions footer sense mida mínima |
| 9 | Evitar re-entrada redundant (3.3.7) | ✅ | N/A en aquest widget |
| 10 | `prefers-reduced-motion` | ✅ | A-W14 + design system |
| 11 | Modals focus trap + Escape | ⚠️ Parcial | Només nou xat (A-W9); RF-C7 i overlays legacy sense spec |
| 12 | Errors no només per color | ⚠️ Parcial | A-W6 pinned/official; online/like/favorit incomplets |
| 13 | `aria-live` contingut dinàmic | ⚠️ Parcial | A-W8 unread; timeline/banner desalineats amb CA-8 |
| 14 | Drag amb alternativa (2.5.7) | ⚠️ Parcial | A-W3 button; dropzone visual sense RF explícit |

**Llegenda:** ✅ cobert · ⚠️ parcial · ❌ forat

---

## RF-n / CA amb requisito a11y

| ID | Superfície UI | Requisit a11y al spec | Verificable |
|----|---------------|----------------------|-------------|
| RF-A1 | Tabs activity | Distinció visual activa | ❌ (falta APG tablist complet) |
| RF-A3 | Tab comunitats + select | Selector subscripcions | ❌ (sense label select) |
| RF-A5 | Composer activity | Paritat funcional | ⚠️ (A-W3 ui-spec; error sense describedby) |
| RF-A6 | Cerca + filtres + favorits | «estrella accessible» | ⚠️ (cerca OK A-W4; filtres/favorits incomplets) |
| RF-C4 | Online dot | Presència STOMP | ❌ (només color) |
| RF-C5 | Composer xat fix | Layout inferior | ❌ (2.4.11 no documentat) |
| RF-C6 | Back + config grup | Navegació fil | ⚠️ (back/config sense aria-label explícits) |
| RF-C7 | Modal configuració | Paritat feature 8 | ❌ (sense focus trap al spec) |
| CA-8 | Deute a11y | ≥3 millores verificables | ⚠️ (objectiu bo; llista no vinculada a A-W) |
| A-W1..A-W15 | Totes (ui-spec §9) | Notes architect | ⚠️ (bons però no RF al spec.md; forats S1–S6) |

---

## Cambios requeridos (per passar a PASS)

1. **Sincronitzar `spec.md`:** actualitzar capçalera (ui-spec ja no és pendent); afegir § «Requisitos de accesibilidad (WCAG 2.2 AA)» que importi A-W1..A-W15 com a requisits vinculants i ampliï CA-8 amb checklist verificable (timeline `aria-live`, botons accions, modals, targets 24 px).

2. **Tabs (RF-A1, A-W2):** especificar implementació APG completa (`button role="tab"`, `aria-controls`, teclat fletxes, panells `role="tabpanel"`); scroll horitzontal amb `tabindex="0"`; canvi de tab amb `aria-live` al timeline i sense focus jump inesperat (3.2.2).

3. **QM (RF-C2..C6, A-W7, A-S1):** badge unread ≥24 px hit area; llista com `ul`/`li` + control semàntic per fila; `aria-label` amb nom, unread i temps; presència textual oltre del dot.

4. **Modals i overlays (RF-C7, A-W9):** estendre focus trap + Escape + retorn de focus a modal configuració, nou xat, esborrar activitat/comentari i participants — referència `modal-focus-trap`.

5. **Composer xat fix (RF-C5, 2.4.11):** documentar `scroll-padding` / prova que focus en missatges no quedi ocult pel composer o capçalera.

6. **Formularis (RF-A3, RF-A6, A-W3):** label per `#maxui-subscriptions` i filtres; error composer amb `aria-describedby`; upload amb botó explícit (2.5.7).

7. **Contrast (A-W11):** verificar i documentar ratios per text muted 12–13px, placeholder i tab inactiu; corregir tokens si cal.

8. **Superfícies «fora mockup» (§10 ui-spec):** afegir nota a11y mínima per `message.mustache`, `comment.mustache`, popovers — almenys botons semàntics i focus visible (tancar deute feature 5).

9. **Compartir / RF pendent:** decidir MVP i afegir RF amb nom accessible o treure de §5.1.

10. **Corregir A-W12** (referència RF errònia) i unificar `aria-live` timeline (CA-8) amb A-W8.

---

## Referències de patrons

- Tabs: WAI-ARIA APG Tabs Pattern  
- Modal: `.agents/skills/accessibility/references/A11Y-PATTERNS.md` §Modal focus trap  
- Errors: A11Y-PATTERNS §Error handling, §Form labels  
- Checklist: `mandatory-accessibility-rules-wcag-aa.md` §AI AGENT SELF-EVALUATION CHECKLIST  
- Deute baseline: `progress/a11y_code_migrate_apps.md` (feature 5 — aquesta migració ha de **millorar**, no només mantenir)

---

## Resultat global

| Document | Resultat | Motiu breu |
|----------|----------|------------|
| `ui-spec.md` §9 | **FAIL** | Base sòlida A-W1..15; forats SERIOUS (badge 20px, tabs APG, modals, 2.4.11, online color-only) |
| `spec.md` | **FAIL** | A11y processual (CA-8) sense disseny vinculant; ui-spec «pendent»; RF sense criteris WCAG verificables |
| **Conjunt feature 12** | **FAIL** | Cal `CHANGES_REQUESTED` a architect/lead-designer abans d’implementació a11y-compliant |
