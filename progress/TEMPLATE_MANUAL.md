# Proves manuals — Feature FEATURE_ID: FEATURE_NAME

| Camp | Valor |
|------|-------|
| Data | FEATURE_DATE |
| Package | `FEATURE_PACKAGE` |
| Spec | `FEATURE_SPEC` |
| Report impl | [`progress/impl_FEATURE_SLUG.md`](./impl_FEATURE_SLUG.md) |

## Prerequisits

<!-- Servidor en marxa, URL base, credencials demo, dades de prova -->

- (ex. API a `http://localhost:8000`, `pnpm start`, credencials demo)

## Escenaris

<!-- Una fila per escenari observable. Almenys un M-n per RF amb impacte visible. -->

| # | RF | Escenari | Passos | Resultat esperat |
|---|-----|----------|--------|------------------|
| M-1 | RF-1 | Login vàlid | 1. … | 200 + `access_token` |
| M-2 | RF-2 | Login invàlid | 1. … | 401 |

## Detall per escenari (opcional)

<!-- Comandos curl copy-pasteable, seqüències llargues de clics, captures -->

### M-1 — (títol)

```bash
# capa API: curl o client HTTP
```

<!-- capa UI: URL → clic → text visible -->

## Notes

<!-- Entorn, limitacions conegudes, dades que cal recrear entre proves -->
