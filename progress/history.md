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

### 2026-07-29 — Feature 13: migrate_ops_logging (`infra`)

- **Report:** [progress/impl_013-migrate_ops_logging.md](./impl_013-migrate_ops_logging.md)
- **Manual:** [progress/manual_013-migrate_ops_logging.md](./manual_013-migrate_ops_logging.md)
- **Review:** [progress/review_013-migrate_ops_logging.md](./review_013-migrate_ops_logging.md) (APPROVED)
- **Resumen:** max-logging JSON + request_id E2E, nginx tenant/route_kind, log_channel workers, excepciones Hub Mongo, hub-client/hub-admin header; cierre sin commit maxserver

### 2026-07-20 — Feature 12: migrate_widget_ui (`ui`)

- **Report:** [progress/impl_012-migrate_widget_ui.md](./impl_012-migrate_widget_ui.md)
- **Manual:** [progress/manual_012-migrate_widget_ui.md](./manual_012-migrate_widget_ui.md)
- **Review:** [progress/review_012-migrate_widget_ui.md](./review_012-migrate_widget_ui.md) (APPROVED)
- **Resumen:** max-ui React 6.0.0 (maxuiactivity + maxuichat) en max-platform; paritat STOMP/chat + activity; flag solo en feed comunidad; polling silencioso 30s; cierre sin commit maxserver

### 2026-07-14 — Feature 11: migrate_hubclient (`hub`)

- **Report:** [progress/impl_011-migrate_hubclient.md](./impl_011-migrate_hubclient.md)
- **Manual:** [progress/manual_011-migrate_hubclient.md](./manual_011-migrate_hubclient.md)
- **Review:** [progress/review_011-migrate_hubclient.md](./review_011-migrate_hubclient.md) (APPROVED)
- **Resumen:** hub-client v0.1.0 en max-platform — flat+nested /info, HubClient X-Oauth-Domain, 11 tests; cierre sin commit maxserver

### 2026-07-14 — Feature 10: migrate_hub_admin_ui (`hub`)

- **Report:** [progress/impl_010-migrate_hub_admin_ui.md](./impl_010-migrate_hub_admin_ui.md)
- **Manual:** [progress/manual_010-migrate_hub_admin_ui.md](./manual_010-migrate_hub_admin_ui.md)
- **Review:** [progress/review_010-migrate_hub_admin_ui.md](./review_010-migrate_hub_admin_ui.md) (APPROVED)
- **Resumen:** hub-admin Angular 20 + hub-api BFF + paritat max-api; smoke abacus+enginyersbcn; cierre sin commit maxserver

### 2026-07-10 — Feature 9: migrate_hub_api_admin (`hub`)

- **Report:** [progress/impl_009-migrate_hub_api_admin.md](./impl_009-migrate_hub_api_admin.md)
- **Manual:** [progress/manual_009-migrate_hub_api_admin.md](./manual_009-migrate_hub_api_admin.md) — smoke manual humà OK
- **Review:** [progress/review_009-migrate_hub_api_admin.md](./review_009-migrate_hub_api_admin.md) (APPROVED)
- **Resumen:** hub-api v0.2.0 REST admin + Mongo hub + syncacl Redis; seed restricted_user; codi a max-platform (commit humà); cierre harness sin commit maxserver

### 2026-07-10 — Feature 7: migrate_blobs_gridfs (`max`)

- **Report:** [progress/impl_007-migrate_blobs_gridfs.md](./impl_007-migrate_blobs_gridfs.md)
- **Manual:** [progress/manual_007-migrate_blobs_gridfs.md](./manual_007-migrate_blobs_gridfs.md)
- **Review:** [progress/review_007-migrate_blobs_gridfs.md](./review_007-migrate_blobs_gridfs.md) (APPROVED)
- **Resumen:** GridFS avatars+attachments en max-api; ingest script; eliminado max_files local; smoke abacus+enginyersbcn; cierre sin commit git

### 2026-07-09 — Feature 8 cierre formal + chat sign-off manual

- **Manual chat:** [progress/manual_chat_widget_local.md](./manual_chat_widget_local.md) — C-1..C-12 revisado OK
- **Feature 8:** ya `done` en `feature_list.json`; cierre sin `feature-close.sh` / sin commit git (decisión humana)
- **Resumen:** chat MVP local cerrado; siguiente hito feature 7 (blobs GridFS desde jethro)

### 2026-07-08 — Chat MVP local (cierre operativo)

- **Audit:** [progress/chat_closure_audit.md](./chat_closure_audit.md)
- **Manual:** [progress/manual_chat_widget_local.md](./manual_chat_widget_local.md)
- **Resumen:** 48 tests automáticos chat + fixes widget (STOMP bolita, historial, multipart, realtime upload, descarga POST). Gaps menores documentados; avatares → feature 7.

### 2026-07-07 — Feature 6: migrate_workers_plan (`workers`)

- **Report:** [progress/impl_006-migrate_workers_plan.md](./impl_006-migrate_workers_plan.md)
- **Manual:** [progress/manual_006-migrate_workers_plan.md](./manual_006-migrate_workers_plan.md)
- **Review:** [progress/review_006-migrate_workers_plan.md](./review_006-migrate_workers_plan.md) (APPROVED)
- **Resumen:** Workers Celery push FCM + syncacl paridad maxbunny; listener Redis unificat; max-api tokens/ACL; smoke local abacus; maxtweety deferit MVP.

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
