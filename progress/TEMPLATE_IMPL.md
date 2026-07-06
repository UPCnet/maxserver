# Implementació — Feature FEATURE_ID: FEATURE_NAME

| Camp | Valor |
|------|-------|
| Data | FEATURE_DATE |
| Package | `FEATURE_PACKAGE` |
| Spec | `FEATURE_SPEC` |
| Implementador | agent / sessió |
| Proves manuals | [`progress/manual_FEATURE_SLUG.md`](./manual_FEATURE_SLUG.md) |

## Resum executiu

<!-- 2–4 frases: què s'ha lliurat i per a qui -->

## Cobertura del spec

<!-- Una fila per RF-n. Enllaça prova manual al document separat (M-n). -->

| RF | Requisit (breu) | On està | Com es verifica |
|----|-----------------|---------|-----------------|
| RF-1 | | `path/to/file.php:42` | test + [M-1](./manual_FEATURE_SLUG.md#m-1) |
| RF-2 | | | test + [M-2](./manual_FEATURE_SLUG.md#m-2) |

## Canvis al codi

### Fitxers nous

- `package/path/to/new-file.ext` — propòsit en una línia

### Fitxers modificats

- `package/path/to/file.ext` — què ha canviat

<!-- Opcional: generat amb `./scripts/impl-report-init.sh <id>-<name>` -->

## Contracte API (només capes API/servici)

| Mètode | Ruta | Auth | Descripció |
|--------|------|------|------------|
| POST | `/api/v1/...` | no | |

## UI (només capes amb superfície UI)

- **Rutes:** `/path` → component
- **Captures:** `progress/assets/<feature>/screenshot-*.png` (opcional)
- **Proves manuals:** [`progress/manual_FEATURE_SLUG.md`](./manual_FEATURE_SLUG.md)

## Verificació automàtica

```bash
./init.sh   # raíz — ha de passar
# comandos addicionals del paquete
```

**Resultat:** (ex. «12 tests OK, Pint OK, build OK»)

## Desviacions del spec

- Cap / llista explícita amb motiu

## Notes tècniques

<!-- Decisions rellevants, deute conegut, dependències per a features següents -->

## Review

<!-- El reviewer omple després d'aprovar -->
- **Veredicte:** (pendent | APPROVED → `progress/review_FEATURE_SLUG.md`)
- **Data review:**
