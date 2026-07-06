---
name: impeccable
description: >-
  Design guidance anti-AI-slop per agents. Usa amb lead-designer, ui-interpreter
  o implementer UI per shape, critique, audit, polish. Requereix instal·lació via
  install-design-skills.sh o npx impeccable skills install.
---

# Impeccable (harness bridge)

Skill pont entre el harness i [Impeccable](https://github.com/pbakaus/impeccable).
La skill completa s'instal·la a `.cursor/skills/impeccable/` (o equivalent).

## Instal·lació

```bash
./scripts/install-design-skills.sh
# o només Impeccable:
npx impeccable@latest skills install
```

Després de instal·lar, recarrega Cursor i llegeix també
`.cursor/skills/impeccable/SKILL.md` si existeix.

## Quan usar-la (harness)

| Fase | Comand Impeccable | Artefacte harness |
|------|-------------------|-------------------|
| Pre ui-spec | `shape` | Notes a `progress/design_shape_<feature>.md` |
| Post ui-spec | `critique` | `progress/design_critique_<feature>.md` |
| Post-codi UI | `audit` | `progress/design_audit_<feature>.md` |
| Pre-ship | `polish` | `progress/design_polish_<feature>.md` |

El **lead-designer** orquestra aquestes passes; no substitueix `accessibility`
(WCAG formal).

## Anti-patterns (aplicar sempre al critique)

- No Inter/Arial/system per defecte sense justificació de marca
- No text gris sobre fons de color (contrast)
- No negre/gris pur — sempre tint
- No tot embolicat en cards ni cards dins cards
- No gradients porpra→blau genèrics
- No bounce/elastic easing (sembla datat)
- No icon tile arrodonit repetitiu sobre cada heading

## CLI determinista (opcional)

```bash
npx impeccable detect <package>/src
npx impeccable detect --fast --json .
```

41 regles sense LLM — útil per validar abans del reviewer.

## Integració amb ui-spec

Quan critiques un `ui-spec.md`:

1. Comprova jerarquia visual vs copy visible
2. Mapeja fonts/colors a tokens (no hex solts sense token)
3. Senyala estats faltants (hover, focus, error, empty)
4. Contrasta amb `specs/<package>-DESIGN-SYSTEM.md` si existeix

## Referències

- Docs: https://impeccable.style
- Repo: https://github.com/pbakaus/impeccable
