# Product Owner (spec) — feature 9 `migrate_hub_api_admin`

**Veredicto:** APPROVED

## Resumen

El spec cubre la brecha real entre feature 5 (solo `/info`) y la consola hub que el usuario espera: **REST admin ulearnhub** en `hub-api`, sin mezclar con UI (feature 10) ni hubclient (11). Alineado con RN-9 (hub `/info`), RN-10 (syncacl→workers) y §7.0.6 DOMAIN.md.

## Trazabilidad RF → RN

| RF | RN / regla | Estado |
|----|------------|--------|
| RF-4, RF-5 | RN-9 — Hub domain config `/info` | OK (extensió Mongo) |
| RF-6..9 | RN-1, RN-2 — OAuth scope `widgetcli`, checktoken | OK |
| RF-14..17 | — (RBAC hub Manager, separat de MAX people) | OK (nova entitat admin_users) |
| RF-23..24 | RN-10 — syncacl via workers Redis, no Rabbit | OK |
| RF-29 | RN-14 matis — `restricted` ≠ Manager hub; documentat | OK |

**RN proposada Modo D (post-implementació):**

| RN | Enunciat |
|----|----------|
| RN-30 | Usuari **Manager** del hub (per domini, `hub.admin_users`) és independent de l'usuari de servei MAX (`restricted_user`, RN-14/15) |

## Coherència alcance

| Pregunta | Verdict |
|----------|---------|
| ¿UI en feature 9? | No — feature 10 explícit |
| ¿MAX /people en hub-api? | No — consola dominio usa max-api |
| ¿Rabbit? | No — Redis/Celery (RN-10) |
| ¿PRE cutover? | Defer ops |
| ¿Dos tenants local? | abacus + enginyersbcn suficient (humano) |

## Criterios acceptance `feature_list.json`

Todos cubiertos por RF-1..RF-30 del spec.
