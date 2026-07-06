# Contrato — UI Spec (UI-Interpreter)

> Artefacto generado por `.cursor/agents/ui-interpreter.md`. Consumido por
> `architect` (al redactar `spec.md`) e `implementer` (contrato visual).

## Ubicaciones

| Alcance | Markdown | JSON | Imágenes fuente |
|---------|----------|------|-----------------|
| Diseño global por capa UI | `specs/<package>-DESIGN.md` | `specs/<package>-DESIGN.ui-spec.json` (opcional) | `specs/assets/design/<package>/` |
| Por feature | `specs/<NNN>-<name>/ui-spec.md` | `specs/<NNN>-<name>/ui-spec.json` | referencia a assets globales |

Plantilla: `specs/_TEMPLATE/ui-spec.md`.

## Secciones obligatorias (Markdown)

1. Mapa de pantallas (ruta ↔ captura ↔ feature)
2. Jerarquía de componentes (árbol + tabla)
3. Paleta y tipografía (hex + mapeo a tokens del design system)
4. Layout (Flexbox/Grid por región)
5. Flujos de interacción y estados
6. Detalle por pantalla (con `![…](…)`)
7. Observaciones de accesibilidad
8. Preguntas abiertas

## Esquema JSON (`ui-spec.json`)

El `ui-interpreter` genera un JSON junto al markdown para parsing automático.

```json
{
  "meta": {
    "package": "<nombre en packages[]>",
    "feature": "NNN-name | null",
    "generatedAt": "ISO-8601",
    "sourceImages": ["specs/assets/design/web/01-login.png"]
  },
  "screens": [
    {
      "id": "login",
      "title": "Login",
      "route": "/login",
      "screenshot": "specs/assets/design/web/01-login.png",
      "relatedFeature": "010-auth"
    }
  ],
  "componentTree": {
    "root": "LoginPage",
    "children": [
      {
        "name": "LoginPage",
        "type": "page",
        "children": [
          { "name": "BrandLogo", "type": "component", "children": [] },
          { "name": "LoginForm", "type": "component", "children": [] }
        ]
      }
    ]
  },
  "designTokens": {
    "colors": [
      {
        "role": "primary",
        "detected": "#2563eb",
        "token": "--color-primary",
        "framework": { "css": "var(--color-primary)" }
      }
    ],
    "typography": [
      {
        "role": "body",
        "family": "Inter",
        "weight": 400,
        "size": "16px",
        "colorToken": "--color-text"
      }
    ],
    "radii": [
      { "role": "button", "value": "8px", "token": "--radius-button" }
    ]
  },
  "layouts": [
    {
      "region": "page",
      "display": "flex",
      "direction": "column",
      "align": "center",
      "justify": "center",
      "gap": "24px",
      "notes": "login centrado vertical"
    }
  ],
  "interactions": [
    {
      "screenId": "login",
      "element": "button#submit",
      "label": "Entrar",
      "events": ["click"],
      "states": {
        "default": { "enabled": true },
        "loading": { "spinner": true, "disabled": true },
        "error": { "ariaLive": "polite", "messageRef": "login-error" }
      }
    }
  ],
  "openQuestions": [
    "Comportamiento del enlace '¿Olvidaste la contraseña?' no visible en mockup"
  ]
}
```

## Integración en el flujo

```text
mockups → ui-interpreter → <package>-DESIGN.md (+ ui-spec.json)
                        ↘ specs/<feature>/ui-spec.md (si acotado)
         architect lee UI spec → spec.md (RF + criterios)
         implementer lee ambos → código + tests
```

## Respuesta en chat (UI-Interpreter)

Una sola línea:

```text
done -> specs/web-DESIGN.md (+ ui-spec.json)
```
