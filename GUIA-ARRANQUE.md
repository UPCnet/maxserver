# Guía de arranque — Template harness

## Qué es este repo

Solo la **capa de gobierno** spec-first. Las **capas de código** (API, web,
móvil, workers…) y su **stack tecnológico** las elige el humano en el prompt;
el `architect` las documenta en:

- `.harness/config.json` → `layout`, `packages[]`
- `specs/PROJECT.md`
- `docs/architecture.md`
- `feature_list.json` → `packages[]`

Si no indicas stack, el `architect` **propone opciones actuales** y pide confirmación.

## Crear el repo del producto

Desde `harness-template`:

```bash
./create-project.sh
```

El script pregunta:

1. Nombre y path
2. **Capas** (separadas por coma, o vacío): `api`, `web`, `api,web`, etc.
   - Vacío → el `architect` las propone al «define el spec del proyecto»
   - Tras aprobación humana: `./scripts/apply-packages.sh --from-proposal`
3. **Agents de disseny** (opcional, un sol «sí/no»): activa els 3 d'un cop —
   `lead-designer`, `ui-interpreter`, `accessibility`.

Si actives disseny, instala les skills externes al projecte nou:

```bash
./scripts/install-design-skills.sh
```

(Impeccable + UI UX Pro Max — ver `.cursor/agents/lead-designer.md`.)

**Layout automático:**

| Capas indicadas | Layout | Git |
|-----------------|--------|-----|
| 0 (vacío) | `pending` | Solo arnés; capas tras spec + `apply-packages.sh` |
| 1 (p. ej. `api`) | `unified` | Un repo: arnés + `api/` en la misma raíz |
| 2+ (p. ej. `api,web`) | `multi-submodules` | Arnés en raíz + submódulo git por capa |

Ejemplos no interactivos:

```bash
# Solo API (un repo, remote del harness)
./create-project.sh -n mi-api -p ~/dev/mi-api --packages api -y --git-init \
  --remote git@github.com:ORG/mi-api.git

# API + web (harness + submódulos con remotes)
./create-project.sh -n mi-product -p ~/dev/mi-product \
  --packages api,web -y --git-init \
  --remote git@github.com:ORG/mi-product.git \
  --submodule-urls api=git@github.com:ORG/api.git,web=git@github.com:ORG/web.git
```

En modo interactivo, tras elegir capas, el script pregunta el **remote del harness**
y, si hay varias capas, el **remote de cada submódulo** (puedes dejarlos vacíos).

Si no indicas URLs de submódulos al crear, enlázalos después:

```bash
cd ~/dev/mi-product
./scripts/scaffold-submodule.sh api git@github.com:ORG/api.git
```

Clone con submódulos:

```bash
git clone --recurse-submodules git@github.com:ORG/mi-product.git
```

## Primer uso con Cursor

1. Abre el proyecto generado en **Cursor Agent**.
2. Indica el stack en el prompt si lo tienes claro (framework, runtime, BD, etc.).
3. «**define el spec del proyecto**» → el `architect` completa stacks, diagrama y roadmap.
4. Si `layout` es `pending`: aprueba capas → `./scripts/apply-packages.sh --from-proposal`
5. Aprueba el spec global.
6. «genera el spec de la feature 2» → implementar → review → `feature-close.sh`.

Flujo completo: [`docs/HARNESS.md`](./docs/HARNESS.md).

## Scaffold de código (cuando toque)

Cuando una feature `spec_ready` indique crear una capa nueva:

1. **Unified:** scaffold en `<capa>/` (mismo repo) con la herramienta del stack acordado.
2. **Multi-submodules:** scaffold dentro del submódulo; si falta el enlace, usa `scaffold-submodule.sh`.
3. Añade `<capa>/init.sh` (lint, test, build) y `<capa>/docs/architecture.md`.
4. `./init.sh` en raíz ejecutará esas puertas cuando existan.

## Verificación

```bash
./init.sh
```
