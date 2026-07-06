# Proves manuals (document separat)

Les **proves manuals** van en un fitxer propi, no dins del report d'implementació:

`progress/manual_<id>-<name>.md`

El humano comprova el lliurament **sense llegir codi** seguint aquest document.

## Quan es crea

1. L'**implementer** omple `progress/manual_*.md` **abans** del reviewer (junt amb `impl_*.md`).
2. El **reviewer** valida que els passos són reproduïbles i cobreixen els RF observables.
3. En tancar la feature, `progress/history.md` enllaça impl + manual + review.

## Plantilla

```bash
./scripts/impl-report-init.sh 002-auth_mock   # genera impl + manual
```

O copia `progress/TEMPLATE_MANUAL.md`.

## Contingut obligatori

| Secció | Obligatori |
|--------|------------|
| Prerequisits (URL, servidor, credencials demo) | sí |
| Taula `M-n` (RF → passos → resultat esperat) | sí |
| Detall per escenari (curl, clics) | recomanat si els passos no caben a la taula |

## Regles

- Almenys **una prova manual per RF** amb comportament observable (API o UI).
- RF només automàtics: fila amb «N/A — cobert per test X».
- En `impl_*.md`, la columna «Com es verifica» enllaça test + **`manual_*.md#M-n`**.
- **Capes API/servici:** preferir `curl` o client HTTP copy-pasteable.
- **Capes UI:** URL, credencials, clics, estat final visible; captures opcionals a `progress/assets/<feature>/`.

## On mirar

| Fitxer | Contingut |
|--------|-----------|
| `progress/manual_<feature>.md` | Passos per comprovar manualment |
| `progress/impl_<feature>.md` | Què s'ha implementat (sense passos manuals) |
| `progress/review_<feature>.md` | Veredicte del reviewer |

Contracte del report d'impl: `docs/impl-report.md`.
