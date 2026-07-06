# Report d'implementació

Cada feature implementada genera:

| Document | Fitxer | Contingut |
|----------|--------|-----------|
| Report d'impl | `progress/impl_<id>-<name>.md` | Què s'ha fet, RF-n, canvis, tests automàtics |
| Proves manuals | `progress/manual_<id>-<name>.md` | Passos per comprovar-ho a mà |
| Review | `progress/review_<id>-<name>.md` | Veredicte del reviewer |
| Product Owner (spec) | `progress/po_spec_<id>-<name>.md` | Coherència de negoci del spec (post-architect) |
| Product Owner (code) | `progress/po_code_<id>-<name>.md` | Regles de domini al codi (post-implementer) |
| Guard (spec) | `progress/guard_spec_<id>-<name>.md` | Auditoria de seguretat del disseny (post-architect) |
| Guard (code) | `progress/guard_code_<id>-<name>.md` | Auditoria de seguretat del codi (post-implementer) |

## Quan es crea

1. L'**architect** deixa el spec → **product-owner** (Modo B) i **guard** (Modo A) en paral·lel.
2. L'**implementer** omple **impl + manual** abans de passar a po/guard (codi).
3. **product-owner** (Modo C) i **guard** (Modo B) escriuen `po_code_*` / `guard_code_*`; el **reviewer** exigeix `APPROVED`.
4. El **reviewer** valida impl, manual (`docs/manual-tests.md`) i escriu review.
5. **product-owner** Modo D actualitza `specs/DOMAIN.md`; en tancar, `progress/history.md` enllaça tot.

## Plantilla

```bash
./scripts/impl-report-init.sh 002-auth_mock
```

Genera `impl_*.md` i `manual_*.md`. L'script afegeix diff git al report d'impl.

## Seccions obligatòries (impl)

| Secció | Qui | Obligatori |
|--------|-----|------------|
| Resum executiu | implementer | sí |
| Cobertura RF-n (enllaça M-n al manual) | implementer | sí |
| Canvis al codi | implementer | sí |
| Verificació automàtica + `./init.sh` | implementer | sí |
| Contracte API / UI | implementer | si aplica al `package` |
| Desviacions | implementer | sí («Cap» si no n'hi ha) |
| Review | reviewer | sí abans de `done` |

Les **proves manuals** no van aquí. Contracte: `docs/manual-tests.md`.

## On mirar després d'implementar

| Fitxer | Contingut |
|--------|-----------|
| `progress/impl_<feature>.md` | Implementació i tests automàtics |
| `progress/manual_<feature>.md` | Com provar-ho manualment |
| `progress/review_<feature>.md` | Veredicte del reviewer |
| `progress/history.md` | Índex cronològic |

## Chat vs disc

El implementer **no** enganxa el diff al chat. Respon:

```
done -> progress/impl_<feature>.md + progress/manual_<feature>.md
```
