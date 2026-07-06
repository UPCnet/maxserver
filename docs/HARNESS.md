# Harness engineering — Template spec-first

> Document de referència per entendre, explicar i **replicar** l'arnés spec-first d'aquest
> monorepo. Serveix com a template per a nous projectes amb agents Cursor.

---

## 1. Què és l'arnés?

L'**arnés** (harness) és la capa de **governança** del repositori: no és codi de producte,
sinó el sistema que obliga a treballar **spec-first**, amb agents especialitzats, verificació
automàtica i traçabilitat.

| Principi | Implementació |
|----------|---------------|
| Spec abans de codi | `specs/` + `feature_list.json` amb estats |
| Un sol fil de treball | Màxim 1 feature `in_progress` |
| Paquet acotat | Cada feature té `package` ∈ `packages[]` (definit a specs/PROJECT.md) |
| Verificació objectiva | `./init.sh` (local + CI) |
| Agents amb rol fix | `.cursor/agents/*.md` |
| Resultats a disc, no al xat | `progress/*` |
| Tancament controlat | `scripts/feature-close.sh` (commit + `done`) |

L'arnés viu a la **arrel** del repo. Les **carpetes de codi** es creen quan el
`architect` defineix les capes a `specs/PROJECT.md`; cada una pot tenir
`<capa>/init.sh` com a puerta de qualitat.

---

## 2. Mapa d'agents i funcions

### 2.1 Diagrama d'agents

```mermaid
flowchart TB
    subgraph human["👤 Humà"]
        H1[Aprova PROJECT.md]
        H2[Aprova spec_ready]
        H3[Aprova feature / «aprova la N»]
    end

  subgraph orchestration["Orquestració"]
        L[leader<br/>Coordina, no codifica]
    end

    subgraph discovery["Descobriment i disseny"]
        E[explorer<br/>Investigació read-only]
        LD[lead-designer<br/>Orquestra UI/UX<br/>opcional]
        UI[ui-interpreter<br/>Mockups → UI spec<br/>requereix visió]
    end

    subgraph specification["Especificació"]
        A[architect<br/>PROJECT.md + spec.md]
        PO[product-owner<br/>DOMAIN.md + audita domini]
    end

    subgraph audit_spec["Auditoria de disseny"]
        GS[guard Modo A<br/>Seguretat del spec]
        AS[accessibility Modo A<br/>A11y del spec<br/>només UI]
    end

    subgraph implementation["Implementació"]
        I[implementer<br/>Codi + tests + reports]
    end

    subgraph audit_code["Auditoria de codi"]
        GC[guard Modo B<br/>Seguretat del codi]
        AC[accessibility Modo B<br/>A11y del codi<br/>només UI]
    end

    subgraph closure["Tancament"]
        R[reviewer<br/>Spec vs codi + CHECKPOINTS]
        FC[feature-close.sh<br/>done + commit]
    end

    H1 --> L
    L --> LD
    L --> E
    L --> A
    LD --> UI
    UI --> A
    LD --> A
    E --> A
    A --> PO
    A --> GS
    A --> AS
    PO --> H2
    GS --> H2
    AS --> H2
    H2 --> I
    I --> PO
    I --> GC
    I --> AC
    PO --> R
    GC --> R
    AC --> R
    R --> PO
    PO --> H3
    H3 --> FC
```

### 2.2 Taula d'agents

| Agent | Fitxer | Escriu codi? | Escriu specs? | Quan s'usa |
|-------|--------|:------------:|:-------------:|------------|
| **leader** | `.cursor/agents/leader.md` | ❌ | ❌ (orquestra) | Per defecte a Cursor Agent; descompon tasques i llança subagents |
| **explorer** | `.cursor/agents/explorer.md` | ❌ | ❌ | Una pregunta concreta sobre el codi; sortida `progress/explore_*.md` |
| **lead-designer** | `.cursor/agents/lead-designer.md` | ❌ | ✅ UI only | Orquestra design system, ui-interpreter, Impeccable, UI UX Pro Max, a11y disseny |
| **ui-interpreter** | `.cursor/agents/ui-interpreter.md` | ❌ | ✅ UI only | Mockups → `ui-spec.md` + `ui-spec.json`; **model amb visió** |
| **architect** | `.cursor/agents/architect.md` | ❌ | ✅ | Modo A: `PROJECT.md` + sembra `feature_list.json`; Modo B: `spec.md` → `spec_ready` |
| **product-owner** | `.cursor/agents/product-owner.md` | ❌ | ✅ `DOMAIN.md` | Modo A: sembra domini; B/C: audita spec/codi; D: actualitza `DOMAIN.md` post-review |
| **guard** | `.cursor/agents/guard.md` | ❌ | ❌ | Modo A: audita spec (OWASP); Modo B: audita codi |
| **accessibility** | `.cursor/agents/accessibility.md` | ❌* | ❌ | Modo A/B: audita a11y (WCAG 2.1 AA); només capes UI (`PROJECT.md`); *Modo C fix explícit |
| **implementer** | `.cursor/agents/implementer.md` | ✅ | ❌ | Implementa **una** feature `spec_ready` al seu `package` |
| **reviewer** | `.cursor/agents/reviewer.md` | ❌ | ❌ | Compara codi vs `spec.md` + `CHECKPOINTS.md`; exigeix po/guard/a11y APPROVED |

### 2.3 Permisos per capa de fitxers

| Capa | Qui pot escriure |
|------|------------------|
| `specs/`, `feature_list.json` | architect, product-owner (`DOMAIN.md`), lead-designer, ui-interpreter (només UI), leader (orquestració) |
| Carpetas de `packages[]` | implementer (i accessibility Modo C si s demana) |
| `progress/` | Tots els agents (reports, audits, explore) |
| `docs/` (contractes) | Humà / architect al definir projecte |

---

## 3. Flux del harness (cicle de vida d'una feature)

### 3.1 Flux global del projecte

```mermaid
stateDiagram-v2
    [*] --> pending: architect sembra feature_list
    pending --> spec_ready: lead-designer + architect Modo B (si UI)
    spec_ready --> spec_ready: po/guard/a11y CHANGES_REQUESTED → architect
    spec_ready --> in_progress: humà aprova + implementer
    in_progress --> in_progress: po/guard/a11y code CHANGES_REQUESTED → implementer
    in_progress --> done: reviewer APPROVED + feature-close.sh
    in_progress --> blocked: bloqueig documentat
    blocked --> in_progress: desbloqueig
    done --> [*]
```

### 3.2 Seqüència detallada (una feature)

```mermaid
sequenceDiagram
    autonumber
    actor H as Humà
    participant L as leader
    participant UI as ui-interpreter
    participant A as architect
    participant PO as product-owner
    participant GS as guard (spec)
    participant AS as accessibility (spec)
    participant I as implementer
    participant GC as guard (code)
    participant AC as accessibility (code)
    participant R as reviewer
    participant S as feature-close.sh

    Note over H,S: Fase 0 — Arranc del projecte (una vegada)
    H->>L: «define el spec del proyecto»
    L->>UI: opcional: mockups globals
    L->>A: Modo A → PROJECT.md + feature_list.json
    A-->>L: specs/PROJECT.md
    L->>PO: Modo A → DOMAIN.md
    PO-->>L: specs/DOMAIN.md
    H->>H: Aprova PROJECT.md

    Note over H,S: Fase 1 — Spec de feature
    H->>L: «genera el spec de la feature N»
    opt UI amb mockups
        L->>UI: ui-spec per feature
        UI-->>L: specs/NNN-name/ui-spec.md
    end
    L->>A: Modo B
    A-->>L: spec.md + status spec_ready
  paral·lel
        L->>PO: audita domini spec
        L->>GS: audita spec
        L->>AS: audita a11y spec (si UI)
    end
    PO-->>L: po_spec APPROVED
    GS-->>L: guard_spec APPROVED
    AS-->>L: a11y_spec APPROVED
    H->>H: Aprova spec_ready

    Note over H,S: Fase 2 — Implementació
    H->>L: «implementa la feature N»
    L->>I: package acotat
    I->>I: codi + tests + impl + manual
    I->>I: ./init.sh verd
  paral·lel
        L->>PO: audita domini codi
        L->>GC: audita codi
        L->>AC: audita a11y codi (si UI)
    end
    PO-->>L: po_code APPROVED
    GC-->>L: guard_code APPROVED
    AC-->>L: a11y_code APPROVED

    Note over H,S: Fase 3 — Review i tancament
    L->>R: review
    R-->>L: review APPROVED
    H->>L: «aprova la feature N»
    L->>PO: Modo D → actualitza DOMAIN.md
    L->>S: feature-close.sh
    S->>S: init.sh + done + commit
```

### 3.3 Estats de `feature_list.json`

| Estat | Significat | Següent pas |
|-------|------------|-------------|
| `pending` | Feature al roadmap, sense spec o sense tancar spec | `architect` Modo B (+ `ui-interpreter` si cal) |
| `spec_ready` | Spec escrit; po/guard/a11y spec OK; **espera aprovació humana** | Humà aprova → `implementer` |
| `in_progress` | Implementació en curs (màx. 1 al repo) | po/guard/a11y code → reviewer → po (DOMAIN) |
| `done` | Tancada amb commit | Següent feature `pending` |
| `blocked` | Impediment documentat a `progress/current.md` | Resoldre bloqueig |

### 3.4 Artefactes generats per feature

| Fase | Fitxers |
|------|---------|
| UI (opcional) | `specs/<id>-<name>/ui-spec.md`, `ui-spec.json` |
| Spec | `specs/<id>-<name>/spec.md` |
| Domini (arranc) | `specs/DOMAIN.md` |
| Auditoria spec | `progress/po_spec_*`, `progress/guard_spec_*`, `progress/a11y_spec_*` |
| Implementació | Codi a `<package>/`, `progress/impl_*`, `progress/manual_*` |
| Auditoria codi | `progress/po_code_*`, `progress/guard_code_*`, `progress/a11y_code_*` |
| Review | `progress/review_*` |
| Domini (post-review) | `specs/DOMAIN.md` actualitzat (product-owner Modo D) |
| Historial | Entrada a `progress/history.md` |
| Tancament | `feature_list.json` → `done`, `progress/current.md` actualitzat, commit git |

---

## 4. Arxius de l'arnés (inventari complet)

### 4.1 Obligatoris a la arrel (validats per `init.sh`)

```
<projecte>/                      # nom triat a create-project.sh
├── init.sh                      # Puerta global: arnés + init de cada paquet
├── feature_list.json            # Roadmap + estat + package per feature
├── AGENTS.md                    # Mapa de navegació per agents
├── CURSOR.md                    # Resum per Cursor Agent (rol leader, primer pas)
├── CHECKPOINTS.md               # C0–C5, P0, S0, A0, D0 (lead-designer)
├── GUIA-ARRANQUE.md             # Onboarding humà (opcional però recomanat)
├── README.md                    # Descripció del producte
│
├── .cursor/
│   ├── agents/                  # Definició de rols (10 agents core+opc.)
│   │   ├── leader.md
│   │   ├── architect.md
│   │   ├── product-owner.md
│   │   ├── lead-designer.md
│   │   ├── ui-interpreter.md
│   │   ├── explorer.md
│   │   ├── implementer.md
│   │   ├── guard.md
│   │   ├── accessibility.md
│   │   └── reviewer.md
│   ├── rules/
│   │   ├── harness-spec-first.mdc   # alwaysApply: spec-first
│   │   ├── harness-leader.mdc       # alwaysApply: leader per defecte
│   │   └── *-<stack>.mdc            # Regles per paquet (opcional)
│   ├── hooks.json
│   └── hooks/
│       ├── session-start.sh
│       └── run-init-on-stop.sh      # Executa ./init.sh al tancar Agent
│
├── docs/
│   ├── HARNESS.md               # ← aquest document
│   ├── architecture.md          # Visió monorepo + capes
│   ├── conventions.md           # Commits, noms, estil
│   ├── verification.md          # Com demostrar que funciona
│   ├── impl-report.md           # Contracte progress/impl_*
│   ├── manual-tests.md          # Contracte progress/manual_*
│   └── ui-spec.md               # Contracte ui-interpreter
│
├── specs/
│   ├── PROJECT.md               # Spec global (plantilla inicial)
│   ├── DOMAIN.md                # Model de domini (product-owner)
│   ├── <package>-DESIGN.md      # UI global per capa (opcional)
│   ├── _TEMPLATE/
│   │   ├── spec.md
│   │   └── ui-spec.md
│   └── assets/design/           # Mockups versionats
│
├── progress/
│   ├── current.md               # Sessió activa
│   ├── history.md               # Log de features tancades
│   ├── TEMPLATE_IMPL.md
│   └── TEMPLATE_MANUAL.md
│
└── scripts/
    ├── apply-packages.sh      # Aplica capes després del spec (layout pending)
    ├── feature-close.sh         # Tancament: done + commit
    └── impl-report-init.sh      # Esquelet impl/manual
```

### 4.2 Per paquet (adaptar al teu stack)

```
<package>/
├── init.sh                      # Lint + test + build del paquet
└── docs/
    ├── architecture.md
    └── conventions.md
```

Els noms de carpeta coincideixen amb `packages[]` (p. ex. `api/`, `web/`, `mobile/`).
En un projecte d'un sol paquet, n'hi ha un de sol i `feature_list.json` usa un únic
valor de `package`. El **stack** de cada capa el defineix el humà al prompt i l'`architect`
a `specs/PROJECT.md`; si no n'hi ha, l'architect proposa opcions actuals.

### 4.3 CI (recomanat)

```
.github/workflows/ci.yml         # Executa ./init.sh
```

---

## 5. Checklist: crear un projecte nou des d'aquest template

### Pas 1 — Copiar l'arnés (sense codi de producte)

**Opció ràpida** (recomanada):

```bash
cd harness-template
./create-project.sh
# Tria: nom, path, capes, agents de disseny (sí/no → 3 agents)
# Layout automàtic: 1 capa → unified | 2+ capes → multi-submodules
```

**Opció manual:** copia només la capa de governança:

| Copiar | No copiar (generar fresh) |
|--------|---------------------------|
| `.cursor/` sencer | Carpetes de `packages[]` (scaffold nou segons stack) |
| `init.sh` (adaptar llista de paquets) | `specs/0xx-*/` de features reals |
| `feature_list.json` (buidar `features: []` o deixar feature 1 plantilla) | `progress/impl_*`, `review_*`, etc. |
| `AGENTS.md`, `CHECKPOINTS.md`, `CURSOR.md` | `node_modules/`, `vendor/`, `dist/` |
| `docs/` (contractes + `HARNESS.md`) | Historial d'un projecte concret |
| `specs/PROJECT.md` (plantilla), `specs/_TEMPLATE/` | `specs/*-DESIGN.md` si no aplica |
| `progress/current.md`, `history.md` (buits), `TEMPLATE_*` | |
| `scripts/` | |
| `.github/workflows/ci.yml` | |

### Pas 2 — Adaptar al teu context

1. **`feature_list.json`**
   - Canvia `project`, `description`, `packages`.
   - Afegeix feature 1: `define_project_spec`.

2. **`init.sh`**
   - Secció 4: llista de paquets (`for pkg in ...`).
   - Secció 2: fitxers obligatoris.

3. **`docs/architecture.md`**
   - Diagrama, stacks, capes per paquet.

4. **`.cursor/rules/`**
   - Regles de stack opcionals (`<package>-<stack>.mdc`) si el humà les demana.
   - Mantén `harness-spec-first.mdc` i `harness-leader.mdc`.

5. **`.cursor/agents/guard.md` / `implementer.md`**
   - El stack concret ve de `specs/PROJECT.md`; no assumir framework al template.

6. **`AGENTS.md`**
   - Taula de paquets i rutes.

### Pas 3 — Scaffold de codi

Per cada paquet, crea el projecte amb l'eina oficial i afegeix `init.sh` que executi:
lint → typecheck → test → build (el que aplique).

Fins que no hi ha codi, `init.sh` del paquet pot fer **WARN** i ometre gates.

### Pas 4 — Primer ús amb Cursor

```bash
./init.sh                        # Ha de passar (o WARN acceptable)
```

A Cursor Agent:

1. `define el spec del proyecto` → architect → aprovar `specs/PROJECT.md`
2. `genera el spec de la feature 2` → architect → po/guard/a11y → aprovar
3. `implementa la feature 2` → implementer → po/guard/a11y → reviewer → po (DOMAIN)
4. `aprova la feature 2` → `feature-close.sh`

---

## 6. Automatització Cursor

| Mecanisme | Fitxer | Efecte |
|-----------|--------|--------|
| Rules always-on | `.cursor/rules/harness-*.mdc` | Spec-first + rol leader a cada sessió Agent |
| Hooks | `.cursor/hooks.json` | `stop` → `./init.sh` (verificació automàtica) |
| Agents | `.cursor/agents/*.md` | Invocables com a subagents (Task) o per prompt explícit |

**Prompts típics del humà:**

| Vols… | Digues… |
|-------|---------|
| Spec global | `define el spec del proyecto` |
| UI des de mockups | adjunta imatges + `genera la UI spec` / lead-designer |
| Spec feature | `genera el spec de la feature N` |
| Implementar | `implementa la feature N` (només si `spec_ready` aprovat) |
| Tancar | `aprova la feature N` |
| Aplicar capes (layout pending) | `aprova les capes` → `./scripts/apply-packages.sh --from-proposal` |

---

## 7. Verificació i checkpoints

### 7.1 `./init.sh` (raíz)

1. Eines base (node, git, pnpm, php…)
2. Fitxers obligatoris de l'arnés
3. Validació `feature_list.json` (estats, màx. 1 `in_progress`, `package` vàlid)
4. `./<package>/init.sh` per cada paquet
5. Resum OK / FAIL

### 7.2 `CHECKPOINTS.md`

| Grup | Qui l'aplica | Què valida |
|------|--------------|------------|
| **C0** | reviewer | Spec-first, RF-n coberts |
| **C1** | reviewer | Arnés complet, init verd |
| **C2** | reviewer | Estat coherent |
| **C3** | reviewer | Arquitectura per capes |
| **C4** | reviewer | Tests reals + manual UI |
| **C5** | reviewer | Lint, build, history, commit |
| **P0** | product-owner | Coherència de domini (`DOMAIN.md`, `po_spec`, `po_code`) |
| **S0** | guard | OWASP, auth, inputs |
| **A0** | accessibility | WCAG 2.1 AA (UI) |
| **D0** | lead-designer | Design critique + audit (UI, si actiu) |

El **reviewer** no pot aprovar sense `po_code`, `guard_code`, `design_audit` (si UI +
lead-designer) i `a11y_code` (si UI) en **APPROVED**.

El **leader** només invoca `lead-designer` per UI/UX; mai `ui-interpreter` directament.

---

## 8. Convencions de comunicació entre agents

**Regla anti-telèfon-descompost:** els subagents escriuen a disc; al xat només una línia:

```
done -> progress/impl_010-app_auth.md + progress/manual_010-app_auth.md
APPROVED -> progress/guard_code_010-app_auth.md
CHANGES_REQUESTED -> progress/review_010-app_auth.md
blocked -> ver progress/current.md
```

El **leader** llegeix els fitxers, no retransmet contingut llarg al humà.

---

## 9. Escalat d'esforç (leader)

| Complexitat | Pipeline |
|-------------|----------|
| Trivial (1 fitxer) | implementer → po/guard/a11y (si UI) → reviewer → po (DOMAIN) |
| Mitjana | architect → po/guard/a11y spec → implementer → po/guard/a11y code → reviewer → po (DOMAIN) |
| UI amb mockups | lead-designer ∥ explore → architect → po/guard/a11y spec → implementer → … |
| Molt complexa | Dividir en features més petites al `feature_list.json` |

---

## 10. Layout del repositori (decidit a `create-project.sh`)

| Aspecte | `unified` (1 capa) | `multi-submodules` (2+ capes) | `pending` (0 capes al crear) |
|---------|-------------------|-------------------------------|------------------------------|
| Quan | `--packages api` | `--packages api,web,mobile` | sense `--packages` |
| `packages[]` | `["api"]` | `["api","web","mobile"]` | `[]` fins `apply-packages.sh` |
| Git | Un sol `.git` a l'arrel | Arnés + submòdul per capa | Només arnés a l'arrel |
| Layout | `unified` | `multi-submodules` | `pending` → unified o multi-submodules |
| Codi | `<capa>/` al mateix repo | `<capa>/` = repo independent | Carpetes després de `apply-packages.sh` |
| `init.sh` | Puertas a `<capa>/init.sh` | `submodule update` + puertas | WARN normal fins aplicar capes |
| `feature-close.sh` | Un commit a l'arrel | Commit submòdul + bump arrel | N/A fins tenir capes |
| Clone | `git clone <url>` | `git clone --recurse-submodules` | `git clone <url>` |
| Enllaçar repos | — | `scaffold-submodule.sh` | `apply-packages.sh` després del spec |

### Flux capes (Opció B — sense `--packages` al crear)

```
1. create-project.sh (layout pending, packages[] buit)
2. «define el spec del proyecto» → architect → progress/packages_proposal.json
3. Humà aprova → ./scripts/apply-packages.sh --from-proposal
4. product-owner Modo A → DOMAIN.md
```

`apply-packages.sh` actualitza `.harness/config.json`, `feature_list.json`, carpetes
`<package>/`, `.gitmodules` (si cal) i marca la proposta com `applied`.

Config persistida a `.harness/config.json` (`layout`, `packageRoots`, `submodules`).

### Flux tancament feature (multi-submodules)

```
1. implementer edita `<package>/` (submòdul)
2. feature-close.sh:
   a) git commit dins `<package>/`  (codi)
   b) git commit a l'arrel          (feature_list, progress, specs, pointer submòdul)
```

Canvis puntuals només a una capa sense feature: PR al repo del submòdul; opcionalment bump del pointer a l'arrel.

---

## 11. Referències ràpides

| Document | Contingut |
|----------|-----------|
| [AGENTS.md](../AGENTS.md) | Mapa operatiu (agents, flux, tancament) |
| [GUIA-ARRANQUE.md](../GUIA-ARRANQUE.md) | Onboarding desenvolupador |
| [CHECKPOINTS.md](../CHECKPOINTS.md) | Criteris objectius de review |
| [docs/architecture.md](./architecture.md) | Arquitectura del producte |
| [docs/conventions.md](./conventions.md) | Commits, noms |
| [docs/verification.md](./verification.md) | Evidència de verificació |
| [.cursor/README.md](../.cursor/README.md) | Integració Cursor |

---

## 12. Resum visual (una pàgina)

```
                    ┌──────────────────────────────────────┐
                    │           ARREL (arnés)              │
                    │  specs/ feature_list progress/ docs/ │
                    │  init.sh  CHECKPOINTS  .cursor/      │
                    └─────────────────┬────────────────────┘
                                      │
          ┌───────────────────────────┼───────────────────────────┐
          ▼                           ▼                           ▼
    ┌───────────┐              ┌─────────────┐              ┌───────────┐
    │  api/     │              │   web/      │              │  mobile/  │
    │ init.sh   │              │  init.sh    │              │ init.sh   │
    │ (stack…)  │              │  (stack…)   │              │ (stack…)  │
    └───────────┘              └─────────────┘              └───────────┘

Flux feature:  pending → [lead-designer] → architect → po/guard/a11y(spec)
               → spec_ready → [humà] → implementer → po/guard/a11y(code)
               → reviewer → product-owner(DOMAIN) → feature-close.sh → done
```
