# AGENTS.md — Mapa de navegación

> Punto de entrada para agentes de IA. Divulgación progresiva.

## 1. Antes de empezar

1. `./init.sh` en la raíz.
2. Lee `specs/PROJECT.md`. Si es plantilla → «define el spec del proyecto».
3. Lee `feature_list.json` (`packages[]` puede estar vacío al inicio).
4. Lee `progress/current.md`.

## 2. Mapa del repositorio

| Ruta | Contenido |
|------|-----------|
| `specs/PROJECT.md` | Visión, **capas del repo**, roadmap |
| `specs/DOMAIN.md` | Modelo de dominio (glossari, RN-n, estats) — custodiat per `product-owner` |
| `feature_list.json` | `packages[]` + features + `package` por feature |
| `docs/architecture.md` | Diagrama y principios (actualizar en feature 1) |
| `docs/HARNESS.md` | Arnés completo |
| `.cursor/agents/` | Roles (core + ui/lead-designer/a11y opcionales) |
| `.harness/config.json` | Agents activos en este proyecto |
| `progress/` | Reports, audits, review |
| `scripts/feature-close.sh` | Cierre `done` + commit |

Las **carpetas de código** viven en la raíz con el nombre acordado en
`packages[]` (p. ej. `api/`, `admin/`). No vienen en el template.

## 3. Reglas duras

- Spec antes que código (`spec_ready` → implementación).
- Una feature `in_progress`.
- Cada feature toca **un** `package` listado en `packages[]`.
- `./init.sh` verde antes de `done`.

## 4. Flujo

```
pending → lead-designer (orquestra ui-interpreter) opc. → architect → product-owner/guard (+ a11y opc.) → spec_ready
→ implementer → product-owner/guard/a11y code → reviewer → product-owner (DOMAIN) → feature-close.sh
```

Detalle: [`docs/HARNESS.md`](./docs/HARNESS.md).
