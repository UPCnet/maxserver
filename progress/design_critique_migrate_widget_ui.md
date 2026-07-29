# Design critique revision — migrate_widget_ui

**Fecha:** 2026-07-14  
**Trigger:** feedback humano post-spec inicial

## Cambios aplicados

1. Eliminado RF-A1/A3/A4 (tabs widget) → RF-H1 (Plone block)
2. RF-A2 explícito: filtres «Darreres / Valorades / Destacades»
3. Estrategia A → **B Vue 3**; Hogan descartado
4. maxui.js combo eliminado; 2 bundles
5. STOMP: paritat C-1..C-12 obligatoria (no «waived»)
6. Compartir: RF-A9 fase 4 (no defer total)
7. Composer: selector comunitats condicional per context host
8. ui-spec: wireframe sense tabs; ActivitySortFilters documentat

## Pendiente a11y re-audit

Specs actualizats; convé re-executar `accessibility` Modo A post-revisió.
