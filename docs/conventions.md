# Convenciones — Monorepo harness

## Commits (Conventional Commits)

`<tipo>(<scope>): <descripción>`

- **scope** recomendado: nombre de capa en `packages[]` (`api`, `web`, …) o `specs` para solo documentación.
- Ejemplos: `feat(web): listado de pacientes`, `fix(api): validación DNI`.

## Features y specs

- IDs de spec: `specs/001-nombre_corto/spec.md` (3 dígitos).
- Nombres de feature en `feature_list.json`: `snake_case`.
- Campo **`package`** obligatorio en cada feature: debe existir en `packages[]`.

## Ramas y PRs

- Una feature = una rama preferiblemente (`feat/001-health`).
- El CI ejecuta `./init.sh` en raíz; debe estar verde para merge.

## Idioma

- Specs y commits: español o catalán según acuerdo del equipo (consistente).
- Código: nombres en inglés (clases, métodos, rutas API).

## Documentación API (si aplica)

- Si el stack expone OpenAPI/Swagger u otro contrato vivo, documenta la ruta en
  `<package>/docs/` y en el spec de la feature.
- **Todo endpoint nuevo** en el mismo PR debe reflejarse en el contrato acordado
  (decoradores, schemas, o spec OpenAPI manual — según stack).
- El spec de la feature sigue siendo el contrato funcional; la doc generada es la
  vista viva del código.
- Al cerrar una feature de capa API, el reviewer comprueba que los paths del spec
  aparecen en el contrato documentado.
