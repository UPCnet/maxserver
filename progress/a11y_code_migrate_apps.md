# Accessibility (code) — feature 5 `migrate_apps_plan`

**Veredicto:** APPROVED

**Data:** 2026-07-02 (re-auditoria post-fix)  
**Scope:** package `ui` (`src/max.ui5.js`) + patch test `max-platform/config/widget-test-local.html`  
**WCAG:** 2.2 nivell AA · UNE-EN 301549  
**Mode:** auditoria post-implementer (Modo B) — re-auditoria després de fixes bloquejants

## Resumen

Els **cinc issues bloquejants del patch feature 5** (cancel·lar preview, errors upload, `aria-live` preview/timeline, idioma CA, target 24 px) estan implementats i verificats al codi de `widget-test-local.html`. El deute estructural de `max.ui5.js` (avatars sense `alt`, focus global ocult, span click-only, popovers sense trap, etc.) roman **acceptat temporalment** d’acord amb spec §2 («Reescritura max.ui5.js» fora d’abast) i la decisió explícita del equip. El patch de test ja no introdueix regressions a11y noves; pot passar al `reviewer` amb pla de modernització widget documentat.

---

## 1. Resolució issues bloquejants (patch feature 5)

| ID anterior | Severitat | Estat | Evidència |
|-------------|-----------|-------|-----------|
| A-C1 | CRITICAL | **Resolt** | `<button type="button" … aria-label="Esborrar fitxer seleccionat">×</button>` — teclat natiu Enter/Space → `click` delegat (`widget-test-local.html` L163–165, L177–192) |
| A-C5 | SERIOUS | **Resolt** | Sense `alert()`; missatge dinàmic amb `role="alert"` + `aria-live="assertive"` (L151–155) |
| A-C6 | SERIOUS | **Resolt** | Text CA: «El fitxer no pot superar els 50MB» (L153) |
| A-C11 | MODERATE | **Resolt** | Regió `#timeline-status` `aria-live="polite"` `aria-atomic="true"` off-screen (L200–201, L209, L221) |
| A-C12 | MODERATE | **Resolt** | `#preview` rep `aria-live="polite"` + `aria-atomic="true"` a `initFilePreview` (L134–137) |
| A-C13 | MODERATE | **Resolt** | `.fa-times` `min-width/min-height: 24px` + `:focus` visible (L47–59) |

### Detall verificat al codi

**Cancel·lar preview (A-C1, A-C13, 2.4.7):**

```163:165:max-platform/config/widget-test-local.html
                html = '<div class="preview-box">…<button type="button" class="fa fa-times" aria-label="Esborrar fitxer seleccionat" title="Esborrar fitxer seleccionat">×</button></div>';
```

- Element natiu `<button>` (no `<i>` click-only).
- Nom accessible en català via `aria-label`.
- Target ≥ 24×24 px i `:focus { outline: 2px solid #0066cc; outline-offset: 2px; }`.

**Errors upload (A-C5, A-C6, 4.1.3):**

```151:155:max-platform/config/widget-test-local.html
            if (event.target.files[0].size > 50000000) {
              var errorMsg = jQuery('<div role="alert" aria-live="assertive" style="color: #c53030; …">El fitxer no pot superar els 50MB</div>');
              jQuery("#preview").append(errorMsg);
```

- Cap crida a `alert()` al fitxer (grep verificat).
- Anunci SR via `role="alert"`; idioma coherent amb `lang="ca"`.

**Feedback dinàmic (A-C11, A-C12, 4.1.3):**

```134:137:max-platform/config/widget-test-local.html
        if (preview.length) {
          preview.attr('aria-live', 'polite');
          preview.attr('aria-atomic', 'true');
```

```200:221:max-platform/config/widget-test-local.html
        if (!jQuery('#timeline-status').length) {
          jQuery('body').append('<div id="timeline-status" aria-live="polite" aria-atomic="true" …></div>');
        }
        …
          jQuery('#timeline-status').text('Publicació enviada. Actualitzant la línia de temps…');
        …
                jQuery('#timeline-status').text('Línia de temps actualitzada.');
```

---

## 2. Hallazgos oberts (deute legacy — no bloquejant feature 5)

| ID | Severitat | WCAG | Hallazgo | Ubicación | Estat |
|----|-----------|------|----------|-----------|-------|
| A-C2 | SERIOUS | 1.1.1 | `<img>` avatar sense `alt` | templates mustache | Deute acceptat |
| A-C3 | SERIOUS | 2.4.7 | `outline: none` global sense `:focus-visible` consistent | `buttons.less`, `maxui.css` | Deute acceptat |
| A-C4 | SERIOUS | 2.1.1 | Esborrar comentari: `<span>` click-only | `comment.mustache` | Deute acceptat |
| A-C7–A-C10 | SERIOUS/MOD | 3.3.2, 4.1.2 | Labels postbox, `aria-expanded`, popover esborrat | widget legacy | Deute acceptat |
| A-C14–A-C18 | MODERATE/MINOR | diversos | Color-only estats, contrast placeholder, `prefers-reduced-motion` | LESS/CSS legacy | Deute acceptat |
| A-N1 | **MINOR** | 3.3.1 | Error 50 MB sense `aria-describedby` cap a `#maxui-file` / `#maxui-img` | patch L153–155 | Acceptable: `role="alert"` anuncia; millora futura |
| A-N2 | **INFO** | — | `title` redundant amb `aria-label` al botó cancel·lar | patch L163 | Opcional neteja |

**Pla remediació:** feature de deute `a11y-widget-modernization` abans de PRO; merge `loadPreviewRender` accessible a `maxuiactivity.js` quan upload passi de test page a bundle.

---

## 3. Cobertura vs spec i implementació

| Àrea feature 5 | Implementat | A11y patch test |
|----------------|-------------|-----------------|
| Upload file/image API | ✅ max-api 0.4.0 | N/A |
| Widget upload manual | ✅ patch test page | ✅ preview/cancel/errors/live |
| Timeline auto-refresh | ✅ `initTimelineRefresh` | ✅ `#timeline-status` |
| Paritat widget legacy | ✅ strangler | Deute preexistent documentat |

Spec §2 exclou reescritura `max.ui5.js`; el patch de prova compleix els requisits a11y del flux nou d’upload sense empitjorar el baseline ratchet (`a11y_max_serious` proxy).

---

## 4. Manual tests a11y

| Pas | Requisit | Estat |
|-----|----------|-------|
| M-a11y-1 | Preview upload + anunci `#preview` | ✅ documentat `manual_migrate_apps.md` L68 |
| M-a11y-2 | Cancel·lar preview per teclat (Tab → Enter) | ✅ L69 |
| M-a11y-3 | Error 50 MB CA + `role="alert"` (no `alert()`) | ✅ L70 |
| M-a11y-4 | Post-upload → `#timeline-status` | ✅ L71 |
| M-a11y-5 | Flux timeline like/comentari només teclat | ⚠️ aspiracional (deute legacy focus/accions) — no bloqueja patch |

---

## 5. Checklist disseny (mandatory rules) — codi patch

| # | Criteri | Patch test | Widget legacy |
|---|---------|------------|---------------|
| 1 | Semàntica (`button`, `label`) | ✅ cancel = `<button>` | ❌ deute |
| 2 | Teclat operable | ✅ cancel + labels upload | ⚠️ parcial |
| 3 | Focus visible | ✅ `.fa-times:focus` | ❌ global outline |
| 4 | Target ≥24 px | ✅ | ❌ altres icones |
| 5 | Errors text + no només color | ✅ `role="alert"` | ⚠️ mix legacy |
| 6 | `aria-live` status | ✅ preview + timeline | ❌ timeline widget |
| 7 | Idioma CA | ✅ errors patch | ⚠️ literals widget mix |

---

## 6. Veredicte final

| Veredicto | **APPROVED** |
|-----------|--------------|
| Motiu | Fixes bloquejants del patch verificats al codi; manual teclat/SR afegit; deute `max.ui5.js` acceptat temporalment amb pla documentat. |
| Següent pas | `reviewer` pot continuar; modernització widget com a deute separat abans de PRO. |

---

## Referències auditades

- `max-platform/config/widget-test-local.html` (post-fix)
- `max-platform/config/maxuiactivity.js` (template `#preview`)
- `maxserver/src/max.ui5.js/` (deute legacy — no re-auditat en profunditat)
- `maxserver/progress/manual_migrate_apps.md` §Accesibilidad
- `maxserver/progress/impl_migrate_apps.md`
- `maxserver/specs/migrate_apps/spec.md` §2
- Auditoria anterior: `progress/a11y_code_migrate_apps.md` (2026-07-02 pre-fix)
