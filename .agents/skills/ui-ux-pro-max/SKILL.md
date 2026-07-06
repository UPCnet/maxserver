---
name: ui-ux-pro-max
description: >-
  Design intelligence multi-plataforma. Genera design systems per indústria,
  estils, paletes i tipografia. Usa amb lead-designer abans de ui-interpreter.
  Requereix install-design-skills.sh o uipro init --ai cursor.
---

# UI UX Pro Max (harness bridge)

Skill pont entre el harness i
[ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill).
La skill completa s'instal·la a `.cursor/skills/ui-ux-pro-max/` (o equivalent).

## Instal·lació

```bash
./scripts/install-design-skills.sh
# o només UI UX Pro Max:
npx uipro-cli@latest init --ai cursor
```

Requereix Python 3.x per al motor de cerca de la skill upstream.

## Quan usar-la (harness)

| Moment | Acció | Sortida |
|--------|-------|---------|
| Arranque projecte UI | Generar design system des del brief | `specs/<package>-DESIGN-SYSTEM.md` |
| Feature nova sense tokens | Completar gaps de color/tipografia | Secció afegida al ui-spec o DESIGN-SYSTEM |
| Landing / marketing | Pattern + style per indústria | §Pattern i §Anti-patterns al DESIGN-SYSTEM |

El **ui-interpreter** consumeix aquest fitxer per mapejar mockups a tokens.

## Format obligatori: `specs/<package>-DESIGN-SYSTEM.md`

```markdown
# Design system — <package>

## Context
- Producte: …
- Indústria / tipus: …
- Superfície: brand | product

## Pattern
- Nom del pattern (p.ex. Hero-Centric, Bento Grid)
- Seccions recomanades
- CTA i conversió

## Style
- Estil principal (p.ex. Soft UI Evolution)
- Keywords visuals
- Performance / a11y notes

## Colors
| Rol | Hex | Token projecte |
|-----|-----|----------------|
| Primary | #… | `--color-primary` |
| … | … | … |

## Typography
- Heading: Família / pesos / mides
- Body: …
- Google Fonts URL (si aplica)

## Effects
- Ombres, transicions (150–300ms), hover

## Anti-patterns (NO fer)
- Llista específica per indústria

## Pre-delivery checklist
- [ ] Contrast 4.5:1 text
- [ ] Focus visible
- [ ] prefers-reduced-motion
- [ ] Responsive 375 / 768 / 1024 / 1440
- [ ] No emojis com a icones (SVG)
```

## Motor de raonament (upstream)

La skill completa inclou:

- 161 regles per tipus de producte
- 67 estils UI, 161 paletes, 57 parells tipogràfics
- 99 guies UX + anti-patterns per sector

Al harness, **materialitza** el resultat al markdown anterior; no deixis la
sortida només al xat.

## Integració amb Impeccable

- ui-ux-pro-max → defineix el **sistema** (què fer)
- impeccable → **critique/audit** (evitar AI slop i incoherències)

Ordre: DESIGN-SYSTEM → ui-interpreter → impeccable critique.

## Referències

- Repo: https://github.com/nextlevelbuilder/ui-ux-pro-max-skill
- CLI: `uipro-cli` (npm)
