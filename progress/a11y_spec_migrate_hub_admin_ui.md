# Accessibility (spec) — feature 10 `migrate_hub_admin_ui`

**Veredicto:** CHANGES_REQUESTED

**Data:** 2026-07-10  
**Scope:** `specs/migrate_hub_admin_ui/spec.md` — login form, tablas principales, navegación (sidebar + navbar)  
**WCAG:** 2.2 nivell AA · UNE-EN 301549  
**Mode:** auditoria de disseny (Modo A) — pre-aprovació humana del spec  
**Fitxers revisats:** `spec.md` (sense `ui-spec.md` associat)

## Resumen

El spec descriu funcionalitat MVP i paritat legacy amb claredat, però **no documenta com** es compleix WCAG 2.2 AA en les superfícies auditades (login, taules, navegació). L’única referència a11y és processual («auditoria post-implementació»), no requisits de disseny verificables per RF. La paritat amb `login.pt` i `master.pt` **empitjora** l’accessibilitat respecte al mínim obligatori (placeholders sense labels, navbar sense skip link, taules tipus DataTables sense semàntica). Cal afegir una secció a11y explícita (o `ui-spec.md` §7) abans de `spec_ready`.

---

## Hallazgos

| ID | Severidad | WCAG | Hallazgo | Ubicación en spec | Recomendación (patró APG / A11Y-PATTERNS) |
|----|-----------|------|----------|-------------------|-------------------------------------------|
| A-S1 | **CRITICAL** | 3.3.2, 4.1.2 | Formulari login sense requisit de `<label>` visible associat (`for`/`id`); RF-1 remet a `login.pt` que usa només `placeholder` | RF-1, §4 «Sin sesión», ref. `login.pt` L24–31 | `form-labels`: label explícit per domain, username, password; `autocomplete="username"` / `current-password`; domini fix en `/{domain}/login` com a text llegible + camp ocult o heading, no placeholder com a únic nom |
| A-S2 | **SERIOUS** | 3.3.1, 4.1.3 | Error credencials (RF-8) «inline» sense patró d’anunci: `aria-invalid`, `aria-describedby`, `role="alert"` / `aria-live` | RF-8, §4 «Sin sesión» | `error-handling`: missatge textual visible + `role="alert"`; focus al primer camp en error; no depèn només de color vermell |
| A-S3 | **SERIOUS** | 3.1.1, 3.1.2 | i18n ca/es/en (RF-22) sense `lang` a `index.html` ni canvi de `lang` en fragments quan canvia idioma | RF-22, §4 estructura SPA | `<html lang="ca">` per defecte; conmutador actualitza `document.documentElement.lang`; strings traduïdes no barregen idiomes sense marcar |
| A-S4 | **SERIOUS** | 2.4.1, 2.4.3 | Shell amb sidebar + navbar fixos (paritat `master.pt` `page-sidebar-fixed page-header-fixed`) sense skip link ni landmark `main` | RF-9, RF-15, RF-21, §4 layout | `skip-link` → `#main-content`; `<nav aria-label="…">` sidebar; `<main id="main-content" tabindex="-1">` per regió de treball |
| A-S5 | **SERIOUS** | 2.4.7, 1.4.11 | Cap estat `:focus-visible` ni tokens de contrast documentats per controls (inputs, botons sidebar, logout) | §4 «Comportamiento UI», absència `ui-spec.md` | Documentar focus visible ≥3:1; prohibir `outline: none` sense alternativa; tokens text ≥4.5:1 |
| A-S6 | **SERIOUS** | 4.1.2, 1.3.1 | Taules (deployments, domains, hub users, users MAX, contexts, exceptions) només com a «tabla amb columnes» sense `<table>`, `<caption>`, `<th scope>` ni capçaleres associades | RF-10, RF-11, RF-12, RF-13, RF-17, RF-19, RF-20, §4 «Carga admin» / «Vacío» | Semàntica de taula nativa o `role="grid"` amb APG Data Grid si cal ordenació; caption o heading proper; missatge buit dins de la taula o regió `aria-live="polite"` |
| A-S7 | **SERIOUS** | 2.1.1, 2.1.2, 4.1.2 | Modal «alta usuario» (RF-17) sense focus trap, Escape, `aria-modal`, retorn de focus | RF-17 | `modal-focus-trap`; preferir `<dialog>`; botó tancar amb nom accessible |
| A-S8 | **SERIOUS** | 4.1.2, 2.1.1 | Navbar: menú «Logged-in domains», avatar, logout, conmutador idioma sense patró de botó/menú accessible | RF-21, RF-22 | Botó amb `aria-expanded`, `aria-haspopup="menu"`; ítems en `<ul role="menu">` o menú natiu; avatar decoratiu `alt=""` + nom d’usuari visible; logout amb text o `aria-label` |
| A-S9 | **MODERATE** | 1.3.5 | Camps login sense `autocomplete` documentat | RF-1 | `autocomplete="username"`, `current-password`; domini com a `organization` o text si no és credencial |
| A-S10 | **MODERATE** | 2.5.8 | Icon buttons (toggle sidebar mòbil, logout, Manager toggle) sense mida mínima 24×24 px | RF-12, RF-21, paritat `master.pt` navbar-toggle | Targets ≥24×24 o espaiat equivalent; documentar a estats UI |
| A-S11 | **MODERATE** | 2.4.11 | Layout fix header/sidebar pot ocultar focus en scroll cap a formularis/taules inferiors | RF-9, RF-15 | `scroll-margin` / `scroll-padding` en elements focusables; verificar focus no completament cobert per navbar sticky |
| A-S12 | **MODERATE** | 4.1.3 | Estats dinàmics (spinner càrrega, alert API vermell, taules buides) sense `aria-live` / `aria-busy` | §4 «Carga admin», «Error API», «Vacío» | Regió `aria-live="polite"` per càrrega i buit; errors API amb text + icona/text, no només color |
| A-S13 | **MODERATE** | 3.3.8 | Autenticació per password sense requisit explícit de permetre enganxar (`paste`) | RF-1, RF-2 | Documentar «no bloquejar paste en password» (COGA / 3.3.8) |
| A-S14 | **MODERATE** | 2.4.6, 4.1.2 | Sidebar navegació sense `aria-current="page"` ni ordre de focus lògic documentat | RF-9, RF-15 | Enllaços actius amb `aria-current="page"`; ordre DOM: skip → header → nav → main |
| A-S15 | **MODERATE** | 1.4.1 | Toggle rol Manager i estats d’error només descrits com a accions visuals sense text d’estat | RF-12 | Estat on/off amb text visible o `aria-pressed` + etiqueta; errors 403/401 amb missatge textual |
| A-S16 | **MINOR** | 2.3.3 | Animacions legacy (`animated fadeInDown`) no abordades; sense `prefers-reduced-motion` | Paritat visual RF-1 | Reduir o desactivar animacions no essencials sota `prefers-reduced-motion: reduce` |
| A-S17 | **INFO** | — | Embed `max.ui5.js` (RF-16) té deute a11y conegut (feature 5); fora d’abast reescritura widget | RF-16, §2 NO entra | Documentar límit: dashboard activity stream hereta deute widget; no bloquejar MVP si s’accepta explícitament al spec |

---

## Checklist de diseño (mandatory rules)

| # | Criteri | Estat | Raó |
|---|---------|-------|-----|
| 1 | Semàntica (`main`, `nav`, `button`, `a`) | ❌ | Només esmenta «shell», «sidebar», «navbar» sense landmarks |
| 2 | Headings jeràrquics (H1→H2…) | ❌ | No documentats per pantalles login/admin/consola |
| 3 | Cada `<input>` amb `<label>` + `for` | ❌ | RF-1 segueix placeholder legacy |
| 4 | `alt` en imatges / icones interactives | ❌ | Avatar (RF-4, RF-21) sense política alt / `aria-label` |
| 5 | Teclat complet + scroll intern `tabindex="0"` | ❌ | Modal i menús desplegables sense requisits |
| 6 | Focus visible i no ocult (2.4.11) | ❌ | Absent del spec |
| 7 | Contrast 4.5:1 / 3:1 UI | ❌ | Sense tokens ni verificació |
| 8 | Target size ≥24×24 px | ❌ | Absent |
| 9 | Evitar re-entrada redundant (3.3.7) | ✅ | N/A en MVP (un sol pas login; «Remember me» defer) |

---

## RF-n con requisito a11y

| RF | Superfície UI | Requisit a11y al spec | Verificable |
|----|---------------|----------------------|-------------|
| RF-1 | Login form | Paritat visual `login.pt` | ❌ (anti-pattern labels) |
| RF-8 | Error login | «error inline» | ❌ (sense ARIA ni focus) |
| RF-9 | Sidebar admin | Llista d’ítems | ❌ (sense `nav` / `aria-current`) |
| RF-10–13 | Taules admin | «tabla» + columnes | ❌ (sense semàntica taula) |
| RF-15 | Sidebar dominio | Llista d’ítems | ❌ |
| RF-17 | Users MAX + modal | Cerca + modal alta | ❌ (modal sense trap) |
| RF-21 | Navbar | Marca, domini, menú, avatar, logout | ❌ (menús sense APG) |
| RF-22 | i18n | ca/es/en | ❌ (sense `lang`) |
| §5 acceptance | a11y | «Auditoría post-implementación» | ❌ (procés, no disseny) |

---

## Cambios requeridos (per passar a APPROVED)

1. **Afegir § «Requisitos de accesibilidad (WCAG 2.2 AA)»** al `spec.md` (o crear `specs/migrate_hub_admin_ui/ui-spec.md` §7) amb requisits vinculants per login, taules i navegació — no només auditoria post-codi.

2. **Login (RF-1, RF-8):** labels visibles per domain/username/password; `autocomplete`; error amb text + `role="alert"` + `aria-invalid`/`aria-describedby`; submit amb `<button type="submit">`; domini fix accessible com a heading o label de sola lectura; `paste` permès en password.

3. **Navegació (RF-9, RF-15, RF-21, RF-22):** skip link; `<nav aria-label>` per sidebar; `<main id="main-content">`; `aria-current="page"`; menú «Logged-in domains» amb patró menu button APG; logout/avatar/toggle mòbil amb nom accessible; `lang` dinàmic; focus visible documentat.

4. **Taules (RF-10–13, RF-17, RF-19, RF-20):** estructura semàntica (`table`/`th scope`/`caption` o equivalent grid APG); missatges buit i càrrega amb `aria-live`; accions per fila (Manager toggle, delete) amb nom accessible; cerca users amb `<label>`.

5. **Modals i alertes (RF-17, §4 estats):** focus trap + Escape per modals; alertes API amb text, no només color.

6. **Criteris d’acceptació:** substituir o complementar «Auditoría a11y post-implementación» per checklists verificables (p. ex. «login operable només teclat», «taules llegibles per SR amb capçaleres», «skip link funcional») referenciades als RF anteriors.

7. **Opcional informatiu:** declarar explícitament deute a11y acceptat del widget `max.ui5.js` (RF-16) amb enllaç a `progress/a11y_code_migrate_apps.md`.

---

## Referències de patrons

- Labels i errors: `.agents/skills/accessibility/references/A11Y-PATTERNS.md` §Form labels, §Error handling  
- Skip link: A11Y-PATTERNS §Skip link  
- Modal: A11Y-PATTERNS §Modal focus trap  
- Checklist: `mandatory-accessibility-rules-wcag-aa.md` §AI AGENT SELF-EVALUATION CHECKLIST
