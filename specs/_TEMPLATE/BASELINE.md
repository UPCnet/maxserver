# BASELINE — Registre de deute i fotografia de salut

> **Plantilla brownfield.** El `adopt-harness.sh` copia aquest fitxer a
> `specs/BASELINE.md`. Es completa a la **Fase 1** (Discovery & Baseline) amb
> mètriques **observades**, sense tocar codi. Veure [`recursos/HARNESS-BROWNFIELD.md`](../../recursos/HARNESS-BROWNFIELD.md).
>
> Aquest document **no jutja**: diu "aquí estem". A partir d'ell, el gate
> (`.harness/baseline.json` + `init.sh` en mode ratchet) impedeix empitjorar.

- **Commit fotografiat:** `<sha>`
- **Data:** `<YYYY-MM-DD>`
- **Estat del gate:** `observe` (encara no bloqueja) | `ratchet` (no empitjorar)

## 1. Salut mesurable (→ `.harness/baseline.json`)

| Dimensió | Valor actual | Llindar al baseline | Eina / com es mesura |
|----------|--------------|---------------------|----------------------|
| Cobertura de tests | `<%>` | `coverage_min` | `<comanda de coverage>` |
| Lint (warnings) | `<n>` | `lint_max_warnings` | `<linter>` |
| Lint (errors) | `<n>` | `lint_max_errors` | `<linter>` |
| Vulnerabilitats high/critical | `<n>` | `security_max_high` | `guard` + `<audit de deps>` |
| Issues a11y serious (si UI) | `<n>` | `a11y_max_serious` | `accessibility` |

> Cada projecte publica aquestes mètriques a `.harness/metrics.json` (contracte:
> `scripts/harness-metrics.example.json`), normalment des de la seva pròpia
> tooling o CI. `init.sh` (ratchet) les compara amb els llindars.

## 2. Bugs coneguts (oberts)

| id / ticket | Símptoma | Mòdul afectat | `type` previst |
|-------------|----------|---------------|----------------|
| `#<n>` | `<…>` | `<ruta>` | `fix` |

## 3. Quarantena (codi conegut, **no tocat encara**)

Codi que existeix, es coneix i **no compleix specs** — s'aïlla fins que una feina
concreta el toqui (llavors: test de caracterització + spec mínim → surt d'aquí).

- `<ruta/al/mòdul/legacy>` — `<per què està en quarantena: sense tests, god-object…>`

## 4. Deute estructural (observacions)

Notes de l'`explorer` / `architect` (no accionables encara, només mapa):

- `<lògica de domini duplicada entre X i Y>`
- `<mòdul god-object: src/...>`
- `<`any` massius / tipatge feble a ...>`

## 5. Regles de domini observades (→ `specs/DOMAIN.md`)

Regles deduïdes del **comportament del codi**, marcades com a **hipòtesi** fins
validació humana amb negoci:

- `RN-1 (observada, no validada)` — `<regla deduïda del codi, amb fitxer:línia>`
