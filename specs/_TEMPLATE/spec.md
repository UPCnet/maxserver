# Spec — &lt;NNN&gt;-&lt;name&gt;: &lt;título de la feature&gt;

> **Plantilla por feature.** El agente `architect` copia esta carpeta a
> `specs/<NNN>-<name>/` y rellena las secciones **antes** de implementar.
> Cuando esté completo, la feature pasa a `spec_ready` y espera aprobación
> humana. Borra esta nota al rellenar.

- **Feature id:** &lt;n&gt;
- **Estado del spec:** draft | spec_ready
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Referència visual (opcional):** [`./ui-spec.md`](./ui-spec.md) si `ui-interpreter` activo.

## 1. Contexto y objetivo

&lt;Por qué existe esta feature y qué cambia para el usuario. 2-3 frases.&gt;

## 2. Alcance

**Entra:**
- &lt;…&gt;

**NO entra (explícito):**
- &lt;…&gt;

## 3. Requisitos funcionales

Observables desde la UI, no implementación. Numéralos para trazarlos a tests.

- **RF-1** — &lt;…&gt;
- **RF-2** — &lt;…&gt;

## 4. Diseño propuesto

- **Paquete / capa:** `&lt;package&gt;` (valor de `packages[]` en feature_list.json).
- **Capas afectadas:** ver `docs/architecture.md` y `&lt;package&gt;/docs/` si existe.
- **Archivos a crear o tocar:** &lt;rutas bajo la carpeta del package&gt;
- **Contrato API** (si aplica): método, ruta, body, respuestas, errores.
- **Modelos / tipos:** &lt;`models/...`&gt;
- **Comportamiento de UI esperado:**

| Estado | Qué ve el usuario |
|--------|-------------------|
| Carga | &lt;…&gt; |
| Vacío | &lt;…&gt; |
| Error | &lt;…&gt; |
| Éxito | &lt;…&gt; |

## 5. Criterios de aceptación

Objetivos y verificables. **Esta lista se copia al `acceptance` de la feature en
`feature_list.json`.** Cada criterio debe poder convertirse en un test o en un
paso de verificación en navegador.

- [ ] &lt;criterio 1, trazable a RF-1&gt;
- [ ] &lt;criterio 2&gt;

## 6. Plan de tests

| RF | Unit (`*.spec.ts`) | Verificación en navegador |
|----|--------------------|----------------------------|
| RF-1 | &lt;…&gt; | &lt;…&gt; |

## 7. Riesgos / preguntas abiertas

- [ ] &lt;lo que falta decidir antes o durante la implementación&gt;
