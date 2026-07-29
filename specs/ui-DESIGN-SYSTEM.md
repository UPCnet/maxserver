# Design system — ui (max-ui.js widget)

> Fragment del design system per al paquet `ui` (`max-platform/packages/max-ui`).
> Nomenclatura alineada amb `max-api`, `max-auth`, etc.
> Generat per **lead-designer** (2026-07-14) a partir dels mockups de migració legacy → nou.
> Consumit per `ui-interpreter`, `architect` i `implementer`.

## Context

- **Producte:** Widget embeddable MAX (activity stream + xat) per Hub, portals Plone i clients legacy.
- **Indústria / tipus:** Enterprise social / intranet educativa (UPCnet).
- **Superfície:** product (widget dins iframe o columna de dashboard).
- **Stack:** React 18 + TypeScript + Vite — `max-platform/packages/max-ui`.
- **Idioma principal:** català (`max.literals.js` → `ca`).

## Pattern

- **Nom:** Card Feed + Compact Inbox
- **Seccions recomanades (activity bundle):**
  1. Composer en targeta (post + adjunts + selector comunitat condicional).
  2. Cerca en pill independent.
  3. **Filtres ordenació** (Darreres / Valorades / Destacades) — no confondre amb tabs Plone.
  4. Feed de targetes amb jerarquia clara (fixat → estàndard).
  5. Panell missatges ràpids (xat bundle).
- **CTA i conversió:** publicar activitat, obrir conversa, iniciar xat nou (`+`).

## Style

- **Estil principal:** Soft UI modern (targetes elevades, radi generós, sense skeuomorfisme).
- **Keywords visuals:** net, airejat, violeta institucional, badges de comptador, presència en línia.
- **Performance / a11y notes:**
  - Transicions 150–200 ms (`ease-out`); respectar `prefers-reduced-motion`.
  - Icon font existent (maxicons) preferible a nous SVG només on cal contrast o mida variable.
  - No dependre del color sol per estats (afegir icona/text).

## Colors

| Rol | Hex | Token LESS (nou) | Legacy (`variables.less`) |
|-----|-----|------------------|---------------------------|
| Primary / accent | `#5E4AE3` | `@ds-color-primary` | `@linkColor` `#007bc0` |
| Primary hover | `#4A38C9` | `@ds-color-primary-hover` | `@hoverLinkColor` |
| Primary subtle | `#EDE9FE` | `@ds-color-primary-subtle` | — |
| Page / shell bg | `#F4F5F7` | `@ds-color-surface-page` | `@secondaryBackgroundColor` `#e8e8e8` |
| Card / input bg | `#FFFFFF` | `@ds-color-surface-card` | `@mainBackgroundColor` |
| Border default | `#E2E5EB` | `@ds-color-border` | `@borderColor` `#cccccc` |
| Border strong | `#CBD0D8` | `@ds-color-border-strong` | `darken(@borderColor, 10%)` |
| Text primary | `#1C1F26` | `@ds-color-text` | `darken(@textColor, 10%)` |
| Text secondary | `#5C6370` | `@ds-color-text-secondary` | `@textColor` `#6f6f6f` |
| Text muted | `#8B93A1` | `@ds-color-text-muted` | `@textColorLT` |
| Text on primary | `#FFFFFF` | `@ds-color-text-on-primary` | `@buttonTextColor` |
| Pinned / fixat | `#C2410C` | `@ds-color-pinned` | — (abans fons `#f2f2f2`) |
| Pinned subtle bg | `#FFF7ED` | `@ds-color-pinned-subtle` | `.maxui-flagged` bg |
| Official badge bg | `#EDE9FE` | `@ds-color-official-bg` | — |
| Official badge text | `#5B21B6` | `@ds-color-official-text` | — |
| Online presence | `#10B981` | `@ds-color-online` | — |
| Unread badge | `#5E4AE3` | `@ds-color-unread` | `@linkColor` (blau) |
| Favorite accent | `#F59E0B` | `@ds-color-favorite` | `@favoriteColor` `#ff9b00` |
| Danger | `#DC2626` | `@ds-color-danger` | `#bd362f` |
| Avatar channel bg | `#EEF0F4` | `@ds-color-avatar-channel` | — |
| Avatar hash icon | `#6B7280` | `@ds-color-avatar-hash` | — |
| Shadow card | `0 1px 3px rgba(28,31,38,.08), 0 1px 2px rgba(28,31,38,.04)` | `@ds-shadow-card` | inset shadows legacy |

### Paletes d’avatar (inicials)

Rotació determinista per `username` (hash) — no aleatòria per render:

| Slot | Fons | Text |
|------|------|------|
| A | `#FBCFE8` | `#9D174D` |
| B | `#FED7AA` | `#C2410C` |
| C | `#DDD6FE` | `#5B21B6` |
| D | `#A7F3D0` | `#047857` |

## Typography

- **Família:** `"Segoe UI", system-ui, -apple-system, BlinkMacSystemFont, "Helvetica Neue", Arial, sans-serif`
  - *Justificació:* evita Inter genèric (anti-AI-slop); paritat amb system stack enterprise; no requereix Google Fonts al widget embed.
- **Mida base:** 14px / 20px line-height (abans 13px/18px Arial).

| Rol | Pes | Mida | Color token |
|-----|-----|------|-------------|
| Page title | 700 | 18px | `@ds-color-text` |
| Tab label | 600 | 13px | `@ds-color-text-secondary` |
| Tab label active | 600 | 13px | `@ds-color-text-on-primary` |
| Card author | 600 | 14px | `@ds-color-text` |
| Card headline | 600 | 16px | `@ds-color-text` |
| Card body | 400 | 14px | `@ds-color-text-secondary` |
| Metadata (data, context) | 400 | 12px | `@ds-color-text-muted` |
| QM header (caps) | 700 | 11px | `@ds-color-text-muted` (letter-spacing 0.06em) |
| QM title | 600 | 14px | `@ds-color-text` |
| QM preview | 400 | 13px | `@ds-color-text-muted` |
| Action label | 500 | 13px | `@ds-color-text-secondary` |
| Badge count | 600 | 11px | `@ds-color-text-on-primary` |

## Spacing

| Token | Valor | Ús |
|-------|-------|-----|
| `@ds-space-1` | 4px | gap icona-text |
| `@ds-space-2` | 8px | padding intern petit |
| `@ds-space-3` | 12px | gap avatar-contingut |
| `@ds-space-4` | 16px | padding targeta |
| `@ds-space-5` | 20px | gap entre targetes |
| `@ds-space-6` | 24px | padding shell / QM panel |

## Border radius

| Token | Valor | Ús |
|-------|-------|-----|
| `@ds-radius-sm` | 6px | chips, tags |
| `@ds-radius-md` | 12px | targetes, imatges embed |
| `@ds-radius-lg` | 16px | composer, QM panel |
| `@ds-radius-pill` | 9999px | tabs, search, badges |
| `@ds-radius-avatar` | 50% | avatars DM |
| `@ds-radius-channel` | 10px | avatar canal (#) |

## Effects

- **Ombra targeta:** `@ds-shadow-card` (veure Colors).
- **Hover targeta:** `box-shadow` lleugerament més profund; `transition: box-shadow 180ms ease-out`.
- **Hover fila QM:** fons `@ds-color-surface-page`.
- **Focus:** `outline: 2px solid @ds-color-primary; outline-offset: 2px` (no eliminar focus legacy sense substitut).
- **Transicions:** 150–200 ms `ease-out`; cap bounce/elastic.

## Anti-patterns (NO fer)

- No Inter/Arial per defecte sense documentar (aquí: system stack explícit).
- No text gris clar sobre fons violeta sense contrast ≥4.5:1.
- No negre pur `#000` — usar `@ds-color-text`.
- No embolicar tot el feed en una única mega-card (cards individuals amb gap).
- No gradient porpra→blau genèric en capçaleres.
- No icon tile arrodonit repetitiu a cada heading.
- No mantenir `text-shadow: 0 1px #fff` global del legacy.
- No badges unread blaus si el nou sistema és violeta (coherència visual).
- No chevron + badge + data competint al mateix angle (QM simplifica).

## Pre-delivery checklist

- [ ] Contrast text ≥4.5:1 (pinned, official, unread badge, tabs actius)
- [ ] Focus visible en tabs, search, composer, files, accions de card, fila QM, `+`
- [ ] `prefers-reduced-motion` desactiva animacions hover shadow
- [ ] Responsive: 320px (embed estret), 768px, 1024px (dashboard Hub 2 columnes)
- [ ] Icones amb text alternatiu o `aria-label` (no només color)
- [ ] Català per defecte; claus noves a `max.literals.js` (`ca`, `es`, `en`)
- [ ] Paritat funcional bundles: `maxuiactivity.js`, `maxuichat.js`, `maxui.js`
- [ ] No trencar selectors JS existents sense shim documentat al spec funcional
