# UI Spec — &lt;package | NNN-name&gt;

> **Plantilla UI-Interpreter.** Borra esta nota al rellenar.
> Generado por el agente `ui-interpreter` a partir de mockups/capturas.

- **Paquete:** `&lt;nombre en packages[]&gt;`
- **Feature (opcional):** &lt;NNN&gt;-&lt;name&gt;
- **Fuentes visuales:** [`../assets/design/&lt;package&gt;/`](../assets/design/)
- **Fecha análisis:** &lt;YYYY-MM-DD&gt;
- **JSON machine-readable:** [`./ui-spec.json`](./ui-spec.json)

## 1. Mapa de pantallas

| # | Pantalla | Ruta propuesta | Captura | Feature relacionada |
|---|----------|----------------|---------|---------------------|
| 1 | &lt;…&gt; | `/…` | `01-….png` | &lt;id&gt; `&lt;name&gt;` |

## 2. Jerarquía de componentes

Árbol de componentes propuesto (según framework acordado en `specs/PROJECT.md`).

```
&lt;PageComponent&gt;
├── &lt;AppHeader&gt;           — logo, perfil
├── &lt;SubHeader&gt;           — título, back (opcional)
├── &lt;main&gt;
│   ├── &lt;SearchBar&gt;       — solo UI si MVP
│   └── &lt;CategoryGrid&gt;
│       └── &lt;CategoryTile&gt; × N
└── &lt;footer&gt; (opcional)
```

| Componente | Tipo | Hijos / slots | Notas |
|------------|------|---------------|-------|
| `AppHeader` | layout | logo, actions | Reutilizar si existe en repo |

## 3. Paleta y tipografía

### Colores detectados → tokens del sistema

| Uso visual | Hex detectado | Token del proyecto | Notas framework |
|------------|---------------|--------------------|-----------------|
| Primario | `#2563eb` | `--color-primary` | variable CSS / tema |
| Fondo página | `#f5f5f5` | `--color-surface` | — |

### Tipografía

| Rol | Familia | Peso | Tamaño aprox. | Color |
|-----|---------|------|---------------|-------|
| Título página | Inter | 700 | 20px | `--color-primary` |
| Cuerpo | Inter | 400 | 16px | `--color-text` |

## 4. Layout (Flexbox / Grid)

| Región | Contenedor | Display | Dirección / columnas | Gap | Notas |
|--------|------------|---------|----------------------|-----|-------|
| Shell | `.app-shell` | flex | row | — | sidebar fijo + main fluid |
| Content | `.workspace` | grid | 2 cols | 16px | cards categorías |

### Breakpoints (si inferidos)

| Breakpoint | Cambio de layout |
|------------|------------------|
| &lt;768px | sidebar colapsado / overlay |

## 5. Flujos de interacción y estados

### &lt;Pantalla / componente&gt;

| Elemento | Evento | Estado inicial | Estados | Resultado visible |
|----------|--------|----------------|---------|-------------------|
| Botón «Entrar» | click | enabled | loading, disabled | navegación / spinner |
| Campo Usuario | focus | empty | filled, error | borde focus-visible |

### Estados globales de pantalla

| Estado | Qué ve el usuario |
|--------|-------------------|
| Carga | skeleton / spinner centrado |
| Vacío | mensaje + CTA |
| Error | banner o inline con sugerencia |
| Éxito | contenido principal |

## 6. Detalle por pantalla

### Pantalla N — &lt;título&gt;

![&lt;alt descriptivo&gt;](./assets/design/&lt;package&gt;/0N-&lt;name&gt;.png)

- **Layout:** &lt;resumen&gt;
- **Copy visible:** &lt;textos literales de la captura&gt;
- **Componentes:** &lt;lista&gt;
- **Acciones:** &lt;botones, enlaces&gt;

## 7. Accesibilidad (observaciones)

- [ ] Contraste texto/fondo ≥ 4.5:1 en &lt;…&gt;
- [ ] Focus visible en controles interactivos
- [ ] Labels asociados a inputs visibles

## 8. Preguntas abiertas

- [ ] &lt;ambigüedad visual; no inventar&gt;
