# Bitácora histórica

> Append-only. Al cerrar cada feature `done`, añade una entrada con enlace al report.
> No se edita lo ya escrito.

## Formato de entrada

```markdown
### YYYY-MM-DD — Feature <id>: <name> (`<package>`)

- **Report:** [progress/impl_<id>-<name>.md](./impl_<id>-<name>.md)
- **Manual:** [progress/manual_<id>-<name>.md](./manual_<id>-<name>.md)
- **Review:** [progress/review_<id>-<name>.md](./review_<id>-<name>.md) (APPROVED)
- **Resumen:** una línea de qué se entregó
```

### 2026-07-03 — Feature 4: migrate_messaging_plan (`infra`)

- **Report:** [progress/impl_migrate_messaging.md](./impl_migrate_messaging.md)
- **Manual:** [progress/manual_migrate_messaging.md](./manual_migrate_messaging.md)
- **Review:** [progress/review_migrate_messaging.md](./review_migrate_messaging.md) (APPROVED)
- **Resumen:** MVP local M1 STOMP gateway + Redis + worker notify; dual tenant + grup 3+ participants verificats; RF-5/RF-8/PRE deferits; feature 8 REST converses oberta.

### 2026-07-06 — Feature 8: migrate_conversations_rest_plan (`max`)

- **Report:** [progress/impl_008-migrate_conversations_rest_plan.md](./impl_008-migrate_conversations_rest_plan.md)
- **Manual:** [progress/manual_008-migrate_conversations_rest_plan.md](./manual_008-migrate_conversations_rest_plan.md)
- **Review:** [progress/review_008-migrate_conversations_rest_plan.md](./review_008-migrate_conversations_rest_plan.md) (APPROVED)
- **Resumen:** REST conversations API v3 completo (RF-1..RF-13); widget chat maxUIChat funcional; manual M-0..M-14 verificat; unit + contract tests PASS.

### 2026-07-02 — Feature 5: migrate_apps_plan (`max`)

- **Report:** [progress/impl_migrate_apps.md](./impl_migrate_apps.md)
- **Manual:** [progress/manual_migrate_apps.md](./manual_migrate_apps.md)
- **Review:** [progress/review_migrate_apps.md](./review_migrate_apps.md) (APPROVED)
- **Resumen:** MVP local abacus max-api + max-auth + nginx + widget timeline; PRE smoke deferit.
