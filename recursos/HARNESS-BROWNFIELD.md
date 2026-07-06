# Harness Brownfield — adopció spec-first en projectes en producció

> **Especificació de metodologia** (branca `v3`). Document de treball.
>
> El [`docs/HARNESS.md`](../docs/HARNESS.md) descriu l'arnés per a projectes **de nova creació**
> (greenfield): repo buit → spec → codi. Aquest document descriu com **adoptar el mateix
> arnés en un projecte que JA està en producció** (brownfield), amb deute tècnic, sense
> specs i sovint amb tests escassos — **sense aturar la producció ni reescriure-ho tot**.
>
> Estratègia base: **incremental / strangler**. Ubicació: **in-place a l'arrel del repo**
> existent (layout `unified`). El codi es queda on és; hi afegim la capa de governança a sobre.

---

## 1. Propòsit i abast

| | Greenfield (`HARNESS.md`) | **Brownfield (aquest doc)** |
|---|---------------------------|------------------------------|
| Punt de partida | Repo buit | Repo en producció amb codi i usuaris |
| Flux | `spec → codi → review` | `entendre → estabilitzar el gate → spec-first endavant` |
| Specs del codi vell | No existeix codi vell | Es generen **retroactivament i només quan es toca** |
| Gate (`init.sh`) | Verd des del primer dia | Arrenca on és el projecte (tolerant) i **s'estreny** |
| Risc dominant | Sobre-enginyeria inicial | **Trencar producció** / paràlisi per anàlisi |
| Objectiu | Construir bé des de zero | **Endreçar, frenar el deute i mantenir** amb seguretat |

**Per a qui:** equips amb projectes ja desplegats que volen implementar millores funcionals,
detectar i corregir bugs, i mantenir el projecte sota governança — sense un "big bang".

**No-objectiu:** reescriure el projecte, assolir 100% de cobertura el dia 1, o re-especificar
tot el codi existent abans de poder treballar. Res d'això és necessari ni recomanable.

---

## 2. Principis brownfield

1. **No-disrupció primer.** Instal·lar l'arnés no pot trencar el build ni el desplegament.
   El primer `init.sh` **observa**, no bloqueja.
2. **El gate arrenca on és el projecte.** Es mesura l'estat actual i es fixa com a **línia base
   (baseline)**. A partir d'aquí, **no empitjorar** (regla del *ratchet*).
3. **Strangler, no big-bang.** El codi nou ben governat **envolta** el vell. El codi vell viu en
   **quarantena** (documentat, intocat) fins que una feina concreta el toca.
4. **Spec retroactiu sota demanda.** Quan toques un mòdul vell, hi poses un spec **mínim** i
   tests de caracterització. Mai s'especifica el codi vell "per endavant i en bloc".
5. **Xarxa de seguretat abans de tocar.** En codi de producció sense tests, **primer** s'escriu un
   **test de caracterització** que captura el comportament actual; després es canvia.
6. **Les hipòtesis es marquen com a hipòtesis.** Els specs i el `DOMAIN.md` reconstruïts a partir
   del codi són **suposicions** fins que un humà que coneix el domini els valida.

---

## 3. Vocabulari nou (respecte al greenfield)

| Terme | Significat | Artefacte |
|-------|-----------|-----------|
| **Baseline / línia base** | Fotografia de salut actual: cobertura, lint, deps amb CVE, bugs coneguts, a11y | `specs/BASELINE.md` + `.harness/baseline.json` |
| **Ratchet (trinquet)** | El gate només es pot **estrènyer**, mai afluixar. Cada millora apuja el llindar | `.harness/baseline.json` (llindars) |
| **Test de caracterització** | Test que captura el comportament **actual** (encara que sigui "incorrecte"), com a xarxa de seguretat abans de modificar | `*.spec` marcat `@characterization` |
| **Quarantena** | Codi vell documentat com a "no tocat encara"; no compleix specs, però es coneix i s'aïlla | Secció a `specs/PROJECT.md` |
| **Regla de l'escolta** (*boy-scout*) | En tocar un mòdul, deixar-lo una mica millor: un test, un spec mínim, sense `any` nous | Política a `docs/conventions.md` |
| **Strangler** | El codi nou governat creix al voltant del vell i el va substituint progressivament | Patró d'operació (Fase 3) |

---

## 4. Visió general: les 4 fases

```mermaid
flowchart LR
    F0["Fase 0\nInstal·lació in-place\n(no-disrupció)"]
    F1["Fase 1\nDiscovery & Baseline\n(read-only)"]
    F2["Fase 2\nGate ratchet\n(init.sh = baseline)"]
    F3["Fase 3\nOperació incremental\nfeat / fix / debt"]
    F4["Fase 4\nEstrènyer el gate\n(periòdic)"]
    F0 --> F1 --> F2 --> F3
    F3 -->|cada N millores| F4
    F4 --> F3
```

| Fase | Una vegada o contínua? | Toca codi? | Sortida principal |
|------|------------------------|:----------:|-------------------|
| 0 — Instal·lació | Una vegada | ❌ | Capa de governança a l'arrel; `init.sh` en mode observació |
| 1 — Discovery & Baseline | Una vegada (refrescable) | ❌ (read-only) | `PROJECT.md` invers, `DOMAIN.md` hipòtesi, `BASELINE.md` (registre de deute) |
| 2 — Gate ratchet | Una vegada | ❌ | `.harness/baseline.json` amb llindars = estat actual |
| 3 — Operació | **Contínua** | ✅ | Features, fixes i deute pagat, tot spec-first |
| 4 — Estrènyer | Periòdica | ❌ | Llindars del gate apujats |

---

## 5. Fase 0 — Instal·lació in-place (sense disrupció)

**Objectiu:** afegir la capa de governança a l'arrel del repo existent sense trencar res.

1. Executar **`./adopt-harness.sh -p <repo> [--packages api,web]`** des del template. Copia
   **només la governança** (`.cursor/`, `init.sh`, `init-brownfield.sh`, `feature_list.json`,
   `AGENTS.md`, `CHECKPOINTS.md`, `specs/`, `progress/`, `scripts/`) **sense tocar codi**:
   - mai sobreescriu fitxers existents (`rsync --ignore-existing`);
   - fa backup `<fitxer>.pre-harness` dels pocs fitxers clau que imposa.
2. Genera `.harness/config.json`:
   ```json
   { "mode": "brownfield", "layout": "unified",
     "packages": ["<carpetes de codi ja existents>"],
     "baseline": ".harness/baseline.json", "metrics": ".harness/metrics.json" }
   ```
   Els `packages[]` **es dedueixen de les carpetes que ja hi ha** (detecció automàtica de
   subcarpetes amb manifest de build; buit = codi a l'arrel, gating via ratchet).
3. El gate brownfield és **`./init-brownfield.sh`** (embolcalla `init.sh` + ratchet). En
   **mode observació** (baseline acabat de crear) **informa i no bloqueja**. Mai falla el primer dia.
4. Commit inicial aïllat: `chore(harness): adopta capa de governança (brownfield)`.

> ⚠️ Regla d'or de la Fase 0: si l'equip fa `git pull` i el seu build segueix funcionant
> exactament igual, la instal·lació és correcta. La governança és additiva.

---

## 6. Fase 1 — Discovery & Baseline (read-only)

**Objectiu:** entendre el que hi ha i mesurar-ho. **Cap canvi de codi.** Tot a disc.

### 6.1 Discovery (mapa del que existeix)

- **`explorer`** (2-4 en paral·lel, read-only) recorre el codebase i escriu
  `progress/explore_*.md`: mòduls, dependències entre capes, punts d'entrada, zones calentes.
- **`architect`** consolida en `specs/PROJECT.md` **en mode invers**: documenta el que el
  projecte **fa avui** (no el que es planeja), amb una secció nova **"Estat actual vs objectiu"**
  i una secció **"Quarantena"** (què es coneix però no es tocarà encara).
- **`product-owner`** reconstrueix `specs/DOMAIN.md` a partir del **comportament observat**,
  marcant cada regla com `RN-n (observada, no validada)` fins que un humà la confirmi.

### 6.2 Baseline (registre de deute)

Es genera `specs/BASELINE.md` + `.harness/baseline.json`. És la **fotografia de salut**:

| Dimensió | Qui la mesura | Exemple de mètrica |
|----------|---------------|--------------------|
| Tests / cobertura | `init.sh` + implementer (read) | `coverage: 12%`, suites que passen / fallen |
| Lint / typecheck | `init.sh` | `eslint: 480 warnings, 0 errors` |
| Seguretat | **`guard`** (baseline OWASP + `audit` de deps) | `3 deps amb CVE high`, endpoints sense authz |
| Accessibilitat (si UI) | **`accessibility`** | `12 issues serious WCAG AA` |
| Bugs coneguts | Humà + product-owner | Llista de bugs reportats oberts |
| Deute estructural | `explorer` / `architect` | Mòduls god-object, lògica duplicada, `any` massius |

El projecte publica les mètriques actuals a `.harness/metrics.json` (contracte:
`scripts/harness-metrics.example.json`), normalment des de la seva tooling o CI.
`.harness/baseline.json` (gestionat per `scripts/harness-baseline.py`):

```json
{
  "mode": "brownfield",
  "status": "observe",          // → "ratchet" després de `harness-baseline.py capture`
  "captured_commit": "<sha>",
  "captured_at": "<YYYY-MM-DD>",
  "thresholds": {
    "coverage_min": 12,
    "lint_max_warnings": 480,
    "lint_max_errors": 0,
    "security_max_high": 3,
    "a11y_max_serious": 12
  },
  "known_bugs": ["#1042 càlcul de quotes", "#1101 timeout export"],
  "quarantine": ["src/legacy/billing/*", "src/utils/old-*"]
}
```

Un llindar `null` = mètrica encara no controlada (el ratchet l'ignora).

> El baseline **no jutja**. Diu "aquí estem". El seu valor és que a partir d'ara
> el gate impedeix empitjorar respecte d'aquí.

---

## 7. Fase 2 — El gate ratchet (`init.sh` que s'estreny)

**Objectiu:** convertir el baseline en una **porta que no es pot afluixar**.

Quan el baseline està complet, s'activa el ratchet amb:

```bash
./scripts/harness-baseline.py capture     # fixa els llindars = estat actual, status → ratchet
```

El gate brownfield és **`./init-brownfield.sh`** (no es modifica el `init.sh` greenfield):

1. Executa `./init.sh` (governança: fitxers, feature_list, puertas de package).
2. Executa `harness-baseline.py check`: **compara `.harness/metrics.json` amb els llindars**:
   - cobertura `>=` `coverage_min`; warnings/errors `<=` el seu màxim;
   - vulnerabilitats high/critical `>` baseline → **FAIL**.
3. En `status: observe` informa però **no bloqueja**; en `status: ratchet` **falla** si empitjores.
4. Mai exigeix la perfecció: exigeix **no empitjorar** respecte de la línia base.

```mermaid
flowchart TB
    A[init.sh] --> B{mètriques actuals}
    B -->|millor o igual que baseline| OK[✅ verd]
    B -->|pitjor que baseline| FAIL[❌ FAIL: has empitjorat X]
    OK --> R{millora real?}
    R -->|sí| RATCHET[Fase 4: apuja el llindar]
    R -->|no| END[continua]
```

**Regla del ratchet:** un PR que **millora** una mètrica pot (i hauria de) **apujar** el llindar
corresponent al `baseline.json`. Un PR mai pot baixar un llindar sense aprovació humana explícita
documentada a `progress/`.

---

## 8. Fase 3 — Operació incremental (el dia a dia)

A partir d'aquí, **tot canvi passa per l'arnés**. Hi ha **tres tipus de treball**. S'afegeix un
camp `type` a cada feature de `feature_list.json`: `feat | fix | debt | chore`.

### 8.1 `feat` — nova funcionalitat

Flux greenfield estàndard (`spec_ready → implementer → audits → reviewer`), amb un afegit:
l'spec inclou una secció **"Integració amb codi existent"** (quins mòduls vells toca i com).
Si toca codi en quarantena → primer test de caracterització (§8.4).

### 8.2 `fix` — bug en producció

```mermaid
flowchart LR
    B[Bug reportat] --> R[1. Reproduir]
    R --> C["2. Test de caracterització\n(RED: captura el bug)"]
    C --> S["3. Spec mínim\n(acceptance: comportament correcte)"]
    S --> I["4. implementer: fix\n(test passa a GREEN)"]
    I --> G[5. guard sobre el diff]
    G --> RV[6. reviewer + init.sh ratchet]
    RV --> FC[feature-close.sh]
```

- El **test que reprodueix el bug** és obligatori (no es tanca un `fix` sense ell).
- L'spec d'un fix és curt: 3-5 línies d'`acceptance`. No cal carpeta `specs/` completa.
- `guard` revisa només el **diff** (no tot el mòdul).

### 8.3 `debt` — pagar deute (regla de l'escolta)

Quan una feina toca un mòdul de **quarantena**, s'obre (o s'aprofita) una feature `type: debt`:

- Afegir tests de caracterització al mòdul tocat.
- Spec retroactiu **mínim** del que aquell mòdul fa (treu-lo de quarantena).
- Millora acotada: tipar el que toques, eliminar un `any`, extreure una funció.
- **No** refactoritzar tot el mòdul "ja que hi som": acotat al que la feina necessita.

> Mètrica de salut: cada feature `feat`/`fix` hauria de deixar el seu radi d'acció una mica
> millor (un test més, un `any` menys). El deute es paga **mentre es treballa**, no en projectes
> de "neteja" aïllats que mai s'aproven.

### 8.4 Tocar codi en quarantena — el protocol

```
1. Existeix test que cobreix el comportament actual?  NO →
2. Escriu test de CARACTERITZACIÓ (captura el que fa AVUI, encara que sembli incorrecte)
3. init.sh verd amb el test nou
4. Ara ja pots canviar el codi amb xarxa de seguretat
5. Treu el mòdul de la llista `quarantine` del baseline (spec mínim escrit)
```

---

## 9. Fase 4 — Estrènyer el gate (periòdic)

Cada cert nombre de features (o per sprint), si les mètriques han millorat de forma sostinguda,
s'**apugen els llindars** del `baseline.json`:

- `coverage_min: 12 → 18` (perquè ja s'hi ha arribat i s'hi vol mantenir).
- `lint_max_warnings: 480 → 400`.
- `security_max_high: 3 → 1`.

Això consolida el progrés: el que s'ha guanyat **no es pot tornar a perdre**. El `reviewer`
valida l'apujada amb evidència a `progress/`.

---

## 10. Adaptacions als artefactes

| Artefacte | Greenfield | **Brownfield** |
|-----------|-----------|----------------|
| `specs/PROJECT.md` | Visió planificada | **Estat actual** del que existeix + secció "Quarantena" + "Estat actual vs objectiu" |
| `specs/DOMAIN.md` | Regles de negoci acordades | Regles **observades del codi**, marcades `(no validada)` fins confirmació humana |
| `specs/BASELINE.md` | — (no existeix) | **Nou:** registre de deute i fotografia de salut |
| `.harness/baseline.json` | — | **Nou:** llindars del ratchet + quarantena + bugs coneguts |
| `feature_list.json` | features `feat` | afegeix camp `type`: `feat \| fix \| debt \| chore` |
| `.harness/config.json` | `mode` absent | `"mode": "brownfield"` |

`feature_list.json` (fragment brownfield):

```json
{
  "id": 23, "name": "fix-quota-calc", "type": "fix", "package": "api",
  "spec": null,
  "acceptance": [
    "GET /invoices/:id retorna quota = base*(1+iva) (RN-7 validada)",
    "Test de caracterització #1042 passa de RED a GREEN",
    "init.sh verd (cobertura no baixa de baseline)"
  ],
  "status": "spec_ready"
}
```

---

## 11. Agents en mode brownfield

Cap agent nou. Canvien els **modes d'ús**:

| Agent | Adaptació brownfield |
|-------|----------------------|
| **explorer** | Protagonista de la Fase 1: mapeja el codi existent (read-only) |
| **architect** | Escriu `PROJECT.md` en **mode invers**; specs retroactius mínims; secció quarantena |
| **product-owner** | Reconstrueix `DOMAIN.md` des del codi, marcant hipòtesis `(no validada)` |
| **guard** | Baseline de seguretat (Fase 1) + audit del **diff** a cada `fix`/`feat` |
| **accessibility** | Baseline a11y (si UI) + audit incremental |
| **implementer** | Escriu **tests de caracterització** abans de tocar codi en quarantena |
| **reviewer** | Aplica el **ratchet** (no-regressió vs baseline) a més dels CHECKPOINTS aplicables |
| **leader** | Orquestra Fase 1 (explorers ∥) i classifica cada feina en `feat`/`fix`/`debt` |

---

## 12. Cas d'ús treballat (de principi a fi)

**Projecte:** API NestJS en producció des de fa 3 anys. Sense tests, lint amb centenars de
warnings, mòdul de facturació (`src/legacy/billing/`) que ningú vol tocar. Hi ha:
(a) un **bug** reportat (#1042: el càlcul de quotes no aplica bé l'IVA) i (b) una **millora**
demanada (afegir filtre per estat al llistat de factures).

**Fase 0 — Instal·lació (dia 1).** S'afegeix `.cursor/`, `init.sh`, `specs/`, `progress/` a
l'arrel. `config.json`: `mode: brownfield`, `packages: ["api"]`. `init.sh` observa i no bloqueja.
El build i el deploy segueixen igual. Commit `chore(harness): …`.

**Fase 1 — Discovery & Baseline (dia 1-2).** Tres `explorer` mapegen mòduls →
`progress/explore_*.md`. `architect` escriu `PROJECT.md` invers i posa `src/legacy/billing/*` a
**quarantena**. `product-owner` reconstrueix `DOMAIN.md`: anota `RN-7: quota = base*(1+IVA)
(observada, no validada)`. `guard` detecta 3 deps amb CVE high. Baseline:
`coverage_min: 0, lint_max_warnings: 512, security_max_high: 3`.

**Fase 2 — Gate (dia 2).** `init.sh` passa a mode ratchet amb aquests llindars. Verd (l'estat
actual compleix la seva pròpia línia base per definició).

**Fase 3a — El bug (#1042, `type: fix`).**
1. Es reprodueix: factura amb IVA 21% retorna quota sense IVA.
2. **Test de caracterització** que captura el bug (RED) — toca `src/legacy/billing/`, que era
   quarantena → es treu de quarantena amb un spec mínim de 4 línies.
3. El humà **valida** `RN-7` amb negoci: el correcte és `base*(1+IVA)`. La regla deixa de ser hipòtesi.
4. `implementer` corregeix; el test passa a GREEN. `init.sh` verd (cobertura ara > 0 → es pot
   apujar el llindar). `guard` revisa el diff. `reviewer` APPROVED. `feature-close.sh`.

**Fase 3b — La millora (filtre per estat, `type: feat`).** Flux estàndard amb spec; secció
"Integració amb codi existent" indica que reusa el repositori de factures existent. Tests nous.
`init.sh` verd.

**Fase 4 — Estrènyer (fi d'sprint).** S'han afegit tests → `coverage_min: 0 → 9`,
`security_max_high: 3 → 1` (resoltes 2 deps). El progrés queda blindat.

**Resultat:** dues entregues reals en producció, el mòdul de facturació surt de quarantena
**documentat i amb tests**, i el projecte no pot empitjorar respecte d'on era. Sense reescriptura,
sense big-bang.

---

## 13. Riscos específics del brownfield + mitigació

| Risc | Mitigació |
|------|-----------|
| `DOMAIN.md` reconstruït **codifica bugs com a regles** | Tota regla neix `(no validada)`; es valida amb negoci abans de fixar-la |
| **Paràlisi per anàlisi** (voler entendre-ho tot abans de tocar res) | Fase 1 és time-boxed i read-only; l'objectiu és un mapa, no exhaustivitat |
| `init.sh` **falla dur** el primer dia i frustra l'equip | Mode observació a Fase 0; ratchet només després del baseline |
| Tocar codi legacy **trenca producció** | Test de caracterització **obligatori** abans de modificar (§8.4) |
| Specs retroactius creixen sense fi | Spec mínim, **només del que es toca**; la resta queda en quarantena |
| El deute mai es paga (sempre "ja ho farem") | Regla de l'escolta integrada al flux: es paga **mentre** es fa `feat`/`fix`, no en projectes a part |
| L'equip percep l'arnés com a fre en un projecte ja "viu" | Comunicar: el gate **no exigeix perfecció, exigeix no empitjorar** |

---

## 14. Checklist d'adopció (resum operatiu)

```
FASE 0  □ Copiar governança a l'arrel (no tocar codi)
        □ config.json: mode=brownfield, packages = carpetes existents
        □ init.sh en mode observació (no bloqueja)
        □ Commit chore(harness) aïllat; verificar que el build segueix igual

FASE 1  □ explorer ∥ → mapa a progress/explore_*.md
        □ architect → PROJECT.md invers + quarantena
        □ product-owner → DOMAIN.md (regles "no validades")
        □ guard/accessibility → baseline de seguretat / a11y
        □ specs/BASELINE.md + .harness/baseline.json

FASE 2  □ init.sh → mode ratchet (compara amb baseline)
        □ Verd amb els llindars = estat actual

FASE 3  □ Classificar cada feina: feat / fix / debt
        □ fix → test de caracterització RED → spec mínim → GREEN
        □ Tocar quarantena → test de caracterització + spec mínim + treure de quarantena
        □ Regla de l'escolta a cada PR

FASE 4  □ Cada N features: apujar llindars del baseline amb evidència
```

---

## 15. Relació amb el harness greenfield

Brownfield és un **mode de transició**, no un destí permanent. Un projecte pot graduar-se cap a
l'operació greenfield estàndard quan:

- La quarantena és buida (tot el codi tocat té spec mínim i tests).
- El `DOMAIN.md` està validat (cap regla `(no validada)`).
- El gate ja no és "no empitjorar" sinó llindars de qualitat absoluts (cobertura objectiu, 0 warnings).

En aquest punt es pot treure `"mode": "brownfield"` del config i operar com un projecte
greenfield normal. **La majoria de projectes viuran molt de temps en brownfield, i això està bé:**
l'objectiu no és arribar a la perfecció, sinó **frenar el deute i poder mantenir amb seguretat**.

---

## 16. Referències

- [HARNESS.md](../docs/HARNESS.md) — arnés greenfield (base d'aquest mode)
- [CHECKPOINTS.md](../CHECKPOINTS.md) — criteris de review (aplicables + ratchet)
- [AGENTS.md](../AGENTS.md) — mapa operatiu d'agents
- `adopt-harness.sh` — adopció in-place (Fase 0) · `init-brownfield.sh` — gate (governança + ratchet)
- `scripts/harness-baseline.py` — baseline/ratchet (`init` / `capture` / `check`)
- `specs/_TEMPLATE/BASELINE.md` · `specs/_TEMPLATE/fix-spec.md` — plantilles brownfield
- `.cursor/agents/explorer.md` — protagonista de la Fase 1
- Patrons de referència: *Strangler Fig* (substitució incremental), *Characterization Tests*
  (xarxa de seguretat en codi legacy), *Ratchet* (mètriques que només milloren)
```
