# Verificación — Monorepo harness

## Regla de oro

El agente **demuestra** que funciona; no afirma "debería ir".

## Nivel 0 — Arnés (siempre)

```bash
./init.sh   # raíz: gobierno + init de cada paquete
```

## Por paquete

Cada capa en `packages[]` debe tener `<package>/init.sh` cuando exista código.
Los comandos concretos (lint, test, build) los define el scaffold del stack
acordado en `specs/PROJECT.md`:

```bash
cd <package> && ./init.sh
```

**Capas con superficie UI** (marcadas en `PROJECT.md`):

- lint, typecheck, test y build según el framework elegido.
- Cambios de UI: servidor dev + pasos en `progress/manual_<feature>.md`.

**Capas API / servicio** (sin UI):

- tests automatizados (unit, integration, e2e HTTP) según stack.
- Features API: evidencia en tests o `progress/manual_<feature>.md` con `curl`/cliente HTTP.

## Cierre de feature

1. `./init.sh` raíz en verde.
2. Cada `RF-n` del spec con test o evidencia.
3. Reviewer `APPROVED` en `progress/review_<feature>.md`.
4. Entrada en `progress/history.md`.
5. `./scripts/feature-close.sh <id>-<name>` — `done` en `feature_list.json` + commit
   Conventional Commits del paquete, specs y `progress/` de la feature.
