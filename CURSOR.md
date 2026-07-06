# Instrucciones para Cursor Agent

> Reglas activas: `.cursor/rules/` · Hooks: `.cursor/hooks.json`

## Rol por defecto: leader

Orquesta spec-first; no implementa código sin rol explícito.

## Primer paso obligatorio

Si `specs/PROJECT.md` es plantilla → «define el spec del proyecto»:

- Capas del repositorio y stacks
- `packages[]` en `feature_list.json` (o `progress/packages_proposal.json` si layout `pending`)
- Roadmap de features
- Tras architect Modo A: si `packages_proposal` → humà aprova → `apply-packages.sh` → `product-owner` → `specs/DOMAIN.md`

## Agents opcionales

Ver `.harness/config.json` — paquet `design` (lead-designer + ui-interpreter + accessibility) puede estar off.

Skills diseño (si disseny actiu): `./scripts/install-design-skills.sh`

Guía: [GUIA-ARRANQUE.md](./GUIA-ARRANQUE.md) · Mapa: [AGENTS.md](./AGENTS.md)
