# Accessibility (code) — feature 4 `migrate_messaging_plan`

**Veredicto:** APPROVED

**Data:** 2026-07-03 (re-auditoria post-fix)  
**Scope:** eines de prova dev — `max-platform/config/chat-test-local.html`, `max-platform/config/chat-test-dual-instance.html`  
**WCAG:** 2.2 nivell AA · UNE-EN 301549  
**Mode:** re-auditoria Modo B (post-fix implementer)

## Resumen

Els fixes aplicats resolen tots els hallazgos **SERIOUS** i **MODERATE** de l'auditoria anterior (A-C1..A-C7). `chat-test-dual-instance.html` assigna ara noms accessibles únics per panell via JS (`aria-label` + text visible de `<label>`); ambdós fitxers inclouen `tabindex="0"` als logs, `:focus-visible` als camps, `role="alert"` en errors, landmark `<main>` i `aria-relevant="additions"`. `manual_migrate_messaging.md` documenta passos a11y bàsics. Eines dev-only — acceptable per reviewer amb deute residual menor (manual SR live opcional).

---

## Hallazgos resolts (auditoria anterior)

| ID | Severidad | Estat | Evidència post-fix |
|----|-----------|-------|-------------------|
| A-C1 | SERIOUS | ✅ Resolt | `initPanel`: labels visibles únics L194–199; `aria-label` inputs L200–201 |
| A-C2 | SERIOUS | ✅ Resolt | `aria-label` contextual connect/disconnect/send L202–204 |
| A-C3 | MODERATE | ✅ Resolt | Log: `aria-label` + `aria-relevant="additions"` L205–207 |
| A-C4 | MODERATE | ✅ Resolt | `tabindex="0"` al log (dual JS L205; local HTML L83, L101) |
| A-C5 | MODERATE | ✅ Resolt | CSS `input:focus-visible, textarea:focus-visible` (dual L31; local L28) |
| A-C6 | MODERATE | ✅ Resolt | `setStatus`: `role="alert"` + `aria-live="assertive"` si error (dual L183–189; local L163–169) |
| A-C7 | MINOR | ✅ Resolt | `<main class="grid">` (dual L68; local L67) |

### Evidència — dual (fixes bloquejants)

```192:207:max-platform/config/chat-test-dual-instance.html
        var panelLabel = cfg.instance + ' ' + cfg.username;
        var labels = root.querySelectorAll('label');
        if (labels[0] && labels[0].firstChild) {
          labels[0].firstChild.textContent = 'Password LDAP — ' + panelLabel + ' ';
        }
        if (labels[1] && labels[1].firstChild) {
          labels[1].firstChild.textContent = 'Missatge — ' + panelLabel + ' ';
        }
        els.pass.setAttribute('aria-label', 'Password LDAP — ' + panelLabel);
        els.message.setAttribute('aria-label', 'Missatge — ' + panelLabel);
        els.connect.setAttribute('aria-label', 'Connectar STOMP — ' + panelLabel);
        els.disconnect.setAttribute('aria-label', 'Desconnectar — ' + panelLabel);
        els.send.setAttribute('aria-label', 'Enviar — ' + panelLabel);
        els.log.setAttribute('tabindex', '0');
        els.log.setAttribute('aria-label', 'Registre STOMP — ' + panelLabel);
        els.log.setAttribute('aria-relevant', 'additions');
```

### Evidència — local (millores)

```27:28:max-platform/config/chat-test-local.html
    button:focus-visible { outline: 2px solid #2563eb; outline-offset: 2px; }
    input:focus-visible, textarea:focus-visible { outline: 2px solid #2563eb; outline-offset: 2px; }
```

```83:83:max-platform/config/chat-test-local.html
      <div class="log" id="user1-log" role="log" aria-live="polite" aria-relevant="additions" tabindex="0" aria-label="Registre STOMP — usuari 1"></div>
```

```160:169:max-platform/config/chat-test-local.html
        function setStatus(text, isError) {
          els.status.textContent = text;
          els.status.className = 'status' + (isError ? ' error' : '');
          if (isError) {
            els.status.setAttribute('role', 'alert');
            els.status.setAttribute('aria-live', 'assertive');
          } else {
            els.status.removeAttribute('role');
            els.status.setAttribute('aria-live', 'polite');
          }
        }
```

---

## Hallazgos oberts (no bloquejants)

| ID | Severidad | WCAG | Hallazgo | Recomanació |
|----|-----------|------|----------|-------------|
| A-R1 | INFO | — | HTML estàtic dual mostra etiquetes genèriques abans d'executar JS; pàgina requereix JS | Acceptable en eina dev |
| A-R2 | MINOR | — | Manual §Accesibilitat no inclou pas explícit «verificar anunci SR en missatge entrant al log» | Opcional afegir pas M-a11y-3 al manual |

Cap issue **CRITICAL**, **SERIOUS** o **MODERATE** obert.

---

## Cobertura vs a11y_spec y spec

| Requisit | Spec / impl | Estat |
|----------|-------------|-------|
| Pàgines prova chat (M1) | `impl_migrate_messaging.md` | ✅ |
| Labels formulari únics (dual) | Fix A-C1 | ✅ |
| `aria-label` botons contextuals (dual) | Fix A-C2 | ✅ |
| Logs amb nom + `aria-relevant` | Fix A-C3 | ✅ |
| Teclat scroll log | Fix A-C4 | ✅ |
| Focus visible inputs | Fix A-C5 | ✅ |
| Errors `role="alert"` | Fix A-C6 | ✅ |
| Landmark `<main>` | Fix A-C7 | ✅ |
| Botons semàntics | — | ✅ `<button type="button">` |
| Idioma CA | — | ✅ `lang="ca"` |
| `a11y_spec` | — | ❌ no existeix (N/A — spec sense RF a11y UI) |

---

## Manual tests a11y

| Pas | Requisit | Estat |
|-----|----------|-------|
| M-a11y-1 | Tab connectar/enviar (local i dual) | ✅ `manual_migrate_messaging.md` L52 |
| M-a11y-2 | Distinció 4 panells dual (SR / labels únics) | ✅ L54 |
| M-a11y-3 | Anunci `aria-live` missatge entrant | ⚠️ impl al codi; pas manual explícit opcional |
| M-a11y-4 | Focus visible botons i camps | ✅ L53 |
| M-a11y-5 | Errors connexió assertius | ✅ L55 |
| M-a11y-6 | Log `tabindex="0"` teclat | ✅ L56 |

---

## Checklist disseny (mandatory rules) — codi

| # | Criteri | chat-test-local | chat-test-dual |
|---|---------|-----------------|----------------|
| 1 | Semàntica (`button`, `label`) | ✅ | ✅ (JS + aria-label) |
| 2 | Teclat operable | ✅ scroll log | ✅ scroll log |
| 3 | Focus visible | ✅ botons + inputs | ✅ botons + inputs |
| 4 | Target ≥24 px | ✅ | ✅ |
| 5 | Errors text (no només color) | ✅ + `role="alert"` | ✅ + `role="alert"` |
| 6 | `aria-live` status/log | ✅ | ✅ |
| 7 | Idioma CA | ✅ | ✅ |

---

## Veredicte final

| Veredicto | **APPROVED** |
|-----------|--------------|
| Motiu | A-C1 i A-C2 (bloquejants) resolts; A-C3..A-C7 i manual §Accesibilitat aplicats. Residual INFO/MINOR acceptable per eines dev. |
| Següent pas | Continuar pipeline: `reviewer` (consultar aquest informe). |

---

## Referències auditades

- `max-platform/config/chat-test-local.html`
- `max-platform/config/chat-test-dual-instance.html`
- `maxserver/progress/impl_migrate_messaging.md`
- `maxserver/progress/manual_migrate_messaging.md`
- `maxserver/progress/a11y_code_migrate_messaging.md` (auditoria anterior CHANGES_REQUESTED)
