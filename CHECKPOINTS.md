# CHECKPOINTS — Evaluación del estado final

> En sistemas multi-agente no se evalúa el camino, se evalúa el destino.
> Estos son los checkpoints objetivos que un juez (humano o IA) puede usar
> para decidir si el proyecto está sano.

## C0 — Spec-first (la feature nació de un spec)

- [ ] `specs/PROJECT.md` está relleno (no es la plantilla) y define alcance y roadmap.
- [ ] La feature implementada tiene un `spec` en `feature_list.json` apuntando a
      su `specs/<id>-<name>/spec.md` (salvo features triviales, cuyo `acceptance`
      hace de spec).
- [ ] La feature pasó por `spec_ready` antes de `in_progress` (no se implementó
      sin spec aprobado).
- [ ] Cada `RF-n` del spec tiene implementación y al menos un test o evidencia
      de verificación en navegador que lo cubre.
- [ ] No se implementó nada que el spec marque como "NO entra".

## C1 — El arnés está completo

- [ ] Existen los archivos base en **raíz**: `AGENTS.md`, `init.sh`,
      `feature_list.json`, `progress/current.md`, `specs/PROJECT.md`.
- [ ] Existen `docs/architecture.md`, `docs/conventions.md`, `docs/verification.md`.
- [ ] La feature tiene `package` listado en `feature_list.json` → `packages[]` y el
      código vive solo en la carpeta acordada para esa capa (salvo specs/progress en raíz).
- [ ] `./init.sh` en raíz termina con exit code 0 (puertas de paquetes si existen).

## C2 — El estado es coherente

- [ ] Como mucho una feature en `in_progress` en `feature_list.json`.
- [ ] Toda feature `done` tiene tests asociados que pasan.
- [ ] `progress/current.md` está vacío o describe la sesión activa.

## C3 — El código respeta la arquitectura

Según `docs/architecture.md` y el doc de la capa (`<package>/docs/`):

- [ ] Capas respetadas (API vs clientes vs workers, según el proyecto).
- [ ] No hay lógica de dominio duplicada entre capas.
- [ ] No hay `any` sin justificar, ni `console.log` de debug, ni TODOs huérfanos.

## C4 — La verificación es real

- [ ] Tests del paquete afectado pasan (según stack en `specs/PROJECT.md`).
- [ ] Camino feliz + al menos un borde/error por `RF-n` relevante.
- [ ] Features de capas con UI: evidencia en `progress/manual_<feature>.md`.
- [ ] Features de capas API/servicio: test HTTP o contrato documentado en el spec cumplido.
- [ ] Endpoints nuevos o modificados: paths documentados en el contrato API acordado (`<package>/docs/`).

## C5 — La sesión se cerró bien

- [ ] Lint, format y typecheck del paquete pasan en verde (si aplica al stack).
- [ ] Build de producción sin errores (si aplica al paquete).
- [ ] No hay archivos sin trackear sospechosos (`dist/`, artefactos de build fuera del `.gitignore`).
- [ ] `progress/history.md` tiene una entrada por la última sesión.
- [ ] El commit sigue Conventional Commits (`feat:`, `fix:`, `test:`, ...).

---

## P0 — Dominio de negocio (rol product-owner)

> L'agent `product-owner` (`.cursor/agents/product-owner.md`) manté
> `specs/DOMAIN.md` i audita en dues fases. El `reviewer` exigeix `po_code` en
> `APPROVED` abans de tancar (salvo `N/A domini` a `po_spec`).

**Post-architect (`progress/po_spec_<feature>.md`):**
- [ ] `specs/DOMAIN.md` existeix i no és només plantilla (salvo primer arranc).
- [ ] Els `RF-n` del spec són coherents amb les `RN-n` i el glossari de DOMAIN.
- [ ] Hallazgos HIGH del PO resolts o documentats al spec abans d'implementar.
- [ ] Veredicte `APPROVED` a `progress/po_spec_<feature>.md` (o `N/A domini` justificat).

**Post-implementer (`progress/po_code_<feature>.md`):**
- [ ] Codi alineat amb regles de domini del `po_spec` i DOMAIN aprovats.
- [ ] Sense comportament de negoci inventat fora del spec.
- [ ] Veredicte `APPROVED` a `progress/po_code_<feature>.md`.

**Post-review (`specs/DOMAIN.md`):**
- [ ] Regles noves de la feature incorporades (product-owner Modo D) abans de `done`.

---

## S0 — Seguridad (rol guard)

> El agente `guard` (`.cursor/agents/guard.md`) audita en dos fases. El
> `reviewer` exige `guard_code` en `APPROVED` antes de cerrar.

**Post-architect (`progress/guard_spec_<feature>.md`):**
- [ ] Modelo de permisos y autenticación coherente con `docs/architecture.md`.
- [ ] Entradas y contratos API con validación documentada (sin confiar solo en el cliente).
- [ ] Sin exposición de datos sensibles ni over-fetching en respuestas diseñadas.
- [ ] Hallazgos CRITICAL/HIGH del guard resueltos o mitigados en el spec.

**Post-implementer (`progress/guard_code_<feature>.md`):**
- [ ] Código alineado con las garantías del `guard_spec` aprobado.
- [ ] Sin vulnerabilidades CRITICAL/HIGH abiertas (OWASP Top 10, inputs, authZ).
- [ ] Dependencias nuevas sin CVEs high/critical sin mitigación documentada.
- [ ] Veredicto `APPROVED` en `progress/guard_code_<feature>.md`.

---

## A0 — Accessibilitat (rol accessibility)

> L'agent `accessibility` (`.cursor/agents/accessibility.md`) audita en dues
> fases. El `reviewer` exigeix `a11y_code` en `APPROVED` per features UI
> (capas amb superfície UI segons `PROJECT.md`) abans de tancar.

**Post-architect (`progress/a11y_spec_<feature>.md`):**
- [ ] Requisits a11y del spec verificables (labels, focus, aria-live, contrast, teclat).
- [ ] `ui-spec.md` amb estats focus/disabled si aplica.
- [ ] Hallazgos CRITICAL/SERIOUS resolts o documentats al spec.

**Post-implementer (`progress/a11y_code_<feature>.md`):**
- [ ] Codi alineat amb garanties `a11y_spec` i RF-n d'accessibilitat del spec.
- [ ] Manual inclou verificació per teclat (i aria-live si aplica).
- [ ] Veredicte `APPROVED` a `progress/a11y_code_<feature>.md`.

---

## D0 — Disseny UI/UX (rol lead-designer)

> L'agent `lead-designer` (`.cursor/agents/lead-designer.md`) orquestra el
> pipeline de disseny (ui-ux-pro-max, ui-interpreter, Impeccable, accessibility
> en fase disseny). El `reviewer` exigeix informes de disseny en `APPROVED` per
> features UI quan `lead-designer` està actiu a `.harness/config.json`.

**Post ui-spec (`progress/design_critique_<feature>.md`):**
- [ ] `specs/<package>-DESIGN-SYSTEM.md` o secció equivalent si calia design system.
- [ ] `ui-spec.md` (+ `ui-spec.json`) alineat amb tokens i anti-patterns del projecte.
- [ ] Hallazgos CRITICAL/SERIOUS del critique resolts o documentats abans de l'architect.
- [ ] Veredicte `APPROVED` a `progress/design_critique_<feature>.md` (o `N/A` sense mockups).

**Post-implementer (`progress/design_audit_<feature>.md`):**
- [ ] Codi UI alineat amb `ui-spec.md` i design system aprovats.
- [ ] Sense anti-patterns Impeccable CRITICAL/SERIOUS oberts (AI slop, contrast evident, jerarquia trencada).
- [ ] Manual inclou verificació visual dels estats clau del ui-spec.
- [ ] Veredicte `APPROVED` a `progress/design_audit_<feature>.md`.

**Si `lead-designer` desactivat:** D0 = `N/A`; l'`architect` documenta UI al `spec.md`.

---

**Cómo usar este archivo:** rol `product-owner` recorre P0; rol `guard` recorre
S0; rol `accessibility` recorre A0; rol `lead-designer` recorre D0; rol revisor
(`.cursor/agents/reviewer.md`) recorre C0–C5 i rechaza si P0 (po code), S0
(guard code), A0 (a11y code, si UI) o D0 (design audit, si lead-designer actiu)
no están en verde.
