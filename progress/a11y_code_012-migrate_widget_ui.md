# Accessibility (code) — feature 12 `migrate_widget_ui`

**Veredicto:** APPROVED

**Data:** 2026-07-20  
**Scope:** `max-platform/packages/max-ui` — activity + chat widgets (React v6)  
**WCAG:** 2.2 nivell AA · UNE-EN 301549  
**Mode:** auditoria de codi (Modo B) — post-implementer  
**Package:** `ui` → `max-platform/packages/max-ui`  
**Referències:** `specs/migrate_widget_ui/spec.md` §3.2 (A-W1..A-W16), `progress/a11y_spec_012-migrate_widget_ui.md`, `progress/impl_012-migrate_widget_ui.md`

## Resumen

El codi React implementa una base a11y **substancialment millor** que el baseline legacy (regions, botons semàntics, `:focus-visible`, `lang`, modals amb `role="dialog"` + Escape, llista QM `ul`/`li`/`button`, `scroll-padding-bottom` al fil). Resten **deutes coneguts** (focus trap complet als modals, `aria-live` al timeline activity, banner «Carrega noves entrades», contrast token `--max-text-muted`) ja assenyalats a l'audit de spec i **acceptats per l'humà per MVP** amb checklist manual OK (2026-07-20). No hi ha barreres **CRITICAL** sense alternativa; els SERIOUS oberts tenen mitigació manual + pla F4 (`spec.md` fase polish a11y).

---

## Hallazgos

| ID | Severidad | WCAG | Hallazgo | Archivo:línea | Recomendación (A11Y-PATTERNS) |
|----|-----------|------|----------|---------------|--------------------------------|
| A-C1 | **SERIOUS** | 2.1.2, 4.1.2 | Modals (`NewChatModal`, `ConversationSettingsModal`, lightbox imatge) tenen Escape i `aria-modal`, però **sense focus trap** ni retorn de focus al trigger | `NewChatModal.tsx:29-36`, `ConversationSettingsModal.tsx:74-81`, `MessageContent.tsx:39-46` | `modal-focus-trap`: Tab cíclic dins `.maxui-modal__panel`; `useRef` trigger + `focus()` en tancar — **defer F4** (MVP manual OK) |
| A-C2 | **SERIOUS** | 4.1.3 | Activity feed sense regió `aria-live="polite"` per prepend/canvi d'ordenació; **LoadNewsBanner** (RF-A6) no implementat | `ActivityFeed.tsx:65-104`, absència `LoadNewsBanner.tsx` | Regió timeline amb `aria-live="polite"`; banner com `<button>` — **defer F4** |
| A-C3 | **SERIOUS** | 1.4.3 | Text `--max-text-muted` (`#8b93a1`) i grisos QM (`#9ca3af`) a 10–13px probablement **<4.5:1** sobre blanc/card | `tokens.css:11`, `ChatApp.css:48-49`, `ActivityApp.css:47-48` | Verificar ratios; ajustar token a ≥4.5:1 — **defer F4** (A-W11) |
| A-C4 | **MODERATE** | 3.3.2, 4.1.2 | `RichTextEditor` (`contentEditable`) sense `<label>`/`aria-label` associat (A-W3) | `RichTextEditor.tsx:386-402`, `PostComposer.tsx:80-90` | `maxui-sr-only` label amb `htmlFor={id}` — F4 |
| A-C5 | **MODERATE** | 4.1.2 | Botó comptador likes només mostra número, sense nom accessible | `ActivityLikes.tsx:47-55` | `aria-label` amb count + literal likes — F4 |
| A-C6 | **MODERATE** | 2.5.8 | Targets <24px: clear filtre actor, tancar preview composer, `maxui-modal__close` | `ActivityApp.css:603-616`, `ChatApp.css:995-1000` | `min-width/min-height: 24px` — F4 |
| A-C7 | **MODERATE** | 3.1.2, 1.4.1 | Dot online `ChatAvatar` amb `aria-label="En línia"` hardcoded | `ChatAvatar.tsx:70-75` | `t(settings.language, 'user_online')` — F4 |
| A-C8 | **MODERATE** | 4.1.2 | Accions modal grup transfer/kick només emoji amb `title` | `ConversationSettingsModal.tsx:181-213` | `aria-label` i18n — F4 |
| A-C9 | **MODERATE** | 2.3.3 | `scrollIntoView({ behavior: 'smooth' })` no respecta `prefers-reduced-motion` | `MessageList.tsx:163` | `behavior: 'auto'` si reduce — F4 |
| A-C10 | **MINOR** | 4.1.2 | `aria-placeholder` no és ARIA estàndard | `RichTextEditor.tsx:393` | Label sr-only + `data-placeholder` — F4 |
| A-C11 | **INFO** | 2.4.1 | Skip link N/A en widget embed | `ActivityApp.tsx`, `ChatApp.tsx` | Landmark `region` suficient |

---

## Cobertura A-W1..A-W16 (spec §3.2)

| ID | Requisit | Estat | Evidència codi |
|----|----------|-------|----------------|
| A-W1 | `role="region"` + `aria-label` | ✅ | `ActivityApp.tsx:55-59`, `ChatApp.tsx:39-43` |
| A-W2 | Filtres ordenació `<button>` + actiu | ✅ | `FeedSort.tsx:34-41` |
| A-W3 | Composer labels + upload explícit | ⚠️ | `PostComposer.tsx`; editor sense label (A-C4) |
| A-W4 | Cerca amb label | ✅ | `FeedSearch.tsx:28-30` |
| A-W5 | Accions card `<button>` + nom/count | ⚠️ | Like/fav/comments OK; count likes (A-C5) |
| A-W6 | Fixat/Oficial text visible | ✅ | `ActivityCard.tsx:98-141` |
| A-W7 | QM `ul`/`li` + fila semàntica | ✅ | `ChatListView.tsx:24-86` |
| A-W8 | `aria-live` timeline + unread | ⚠️ | Unread + fil OK; activity timeline ❌ (A-C2) |
| A-W9 | Modals trap + Escape | ⚠️ | Escape ✅; trap ❌ (A-C1) |
| A-W10 | `:focus-visible` visible | ✅ | `global.css:17-20` |
| A-W11 | Contrast verificat | ⚠️ | Tokens; muted pendent (A-C3) |
| A-W12 | Touch targets ≥24px | ⚠️ | Majoria OK; A-C6 |
| A-W13 | Avatars `alt` correcte | ✅ | `ActivityAvatar.tsx`, `ChatAvatar.tsx` |
| A-W14 | `prefers-reduced-motion` | ⚠️ | `tokens.css:46-49` parcial |
| A-W15 | `lang` al contenidor | ✅ | `lang={settings.language}` |
| A-W16 | Missatges/comentaris + scroll-padding | ✅ | `MessageList.tsx`, `ChatApp.css:336` |

---

## Manual tests a11y

| Prova | Estat | Nota |
|-------|-------|------|
| Checklist A-W1..A-W16 humà | ✅ | Confirmació humana 2026-07-20 |
| Focus composer no ocult (2.4.11) | ✅ | `scroll-padding-bottom: 5rem` |
| aria-live unread STOMP | ✅ | Badge + fil missatges |
| Modal Escape | ✅ | NewChat + Settings modals |

---

## Cambios requeridos

**Cap per tancar MVP** — residual a **F4 polish a11y**:

1. Focus trap + retorn focus (A-C1).
2. `aria-live` feed activity + LoadNewsBanner (A-C2).
3. Contrast `--max-text-muted` (A-C3).
4. Label editor ric, targets 24px, i18n online (A-C4..A-C8).
5. Reduced motion scroll (A-C9).
