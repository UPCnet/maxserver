# Sesión actual

- **Feature en curso:** _ninguna_
- **Última cerrada:** 4 — `migrate_messaging_plan` (`done`, 2026-07-03)
- **Anterior:** 5 — `migrate_apps_plan` (2026-07-02)

## Próximo paso

1. **Aprovar spec feature 8** → `specs/migrate_conversations_rest/spec.md` (`spec_ready`)
2. PO + guard (spec) → implementar paritat REST converses (max-api)
3. Feature 6 `migrate_workers_plan` (`spec_ready`) — push, syncacl, topology-reconcile

## Estat stack local

| Component | Estat |
|-----------|-------|
| max-realtime M1 | **DONE** — STOMP + Redis + dual tenant + grup 3+ |
| max-api converses | **parcial** — GET + POST missatge; feature 8 pendent |
| max-workers | conversations consumer actiu |

Detall feature 4: [`impl_migrate_messaging.md`](impl_migrate_messaging.md) · [`manual_migrate_messaging.md`](manual_migrate_messaging.md)
