# Product Owner (spec) — feature 10 `migrate_hub_admin_ui`

**Veredicto:** APPROVED

## Resumen

El spec cierra la brecha planificada a §7.0.6 de `DOMAIN.md`: UI Angular 20 que consume **hub-api** (admin root, RN-30/31) i **max-api** (consola per domini, flux §5) sense duplicar REST ni contradir RBAC hub. Login BFF (`/api/auth/*`) és paritat explícita del legacy Pyramid (`login.py`) diferit de feature 9. Deferrals MVP (impersonate G-C1, `/info/api`, maxUIChat) documentats i coherents amb l’excepcions §6.

## Trazabilidad RF → RN

| RF | RN / regla | Estado |
|----|------------|--------|
| RF-1, RF-8 | — (UX login; paritat legacy `login.pt`) | OK |
| RF-2 | RN-1, RN-12 — grant `password`, scope `widgetcli` via Osiris del domini | OK |
| RF-3 | RN-3, RN-6 — `POST /people` amb `notifications=true` (provisioning usuari MAX al login; paritat `get_max_user_data`) | OK |
| RF-4 | RN-30 — `hub_roles[]` des de `hub.admin_users`, no `X-Oauth-Roles` | OK |
| RF-5, RF-6 | RN-2, RN-31 — headers `X-Oauth-*`; `checktoken` + cache 60s a `/api/auth/me` | OK |
| RF-7 | — (logout stateless; paritat `domain_logout` / `logout`) | OK |
| RF-9..RF-13 | RN-30, RN-31 — CRUD admin `/api/*` requereix Manager hub; excepcions hub via hub-api | OK |
| RF-14 | RN-31 — `X-Oauth-Domain` = domini d’autenticació (`root_auth_domain` legacy) | OK |
| RF-15..RF-17 | RN-1, RN-3 — consola dominio: OAuth `widgetcli` + REST max-api (people, subscriptions) | OK |
| RF-16 | RN-1, RN-6, RN-11 (parcial) — embed `max.ui5.js` amb token widget; STOMP via max-realtime | OK |
| RF-18 | — (tester REST MVP; introspecció legacy defer G-2) | OK |
| RF-19 | RN-3 — contexts i subscripcions via max-api (embed `subscribedTo[]`) | OK |
| RF-20 | — (exceptions MAX `max-api`; no hub-api — paritat legacy) | OK |
| RF-21, RF-22 | — (shell UI, i18n `ca` default; paritat `master.pt`) | OK |
| RF-23..RF-26 | RN-9 — nginx `:8882` SPA + `/info` + `/api/` sense regressió feature 9 | OK |
| RF-27, RF-28 | RN-30 — smoke `restricted_user` per domini (seed `instances.ini` = Manager hub local) | OK |

**RN proposades Modo D (post-implementació):** cap obligatòria — la feature materialitza el flux §5 «Admin hub REST» + consola dominio ja descrit; només cal marcar feature 10 tancada a §7.0.6 si el review confirma paritat MVP.

## Coherència alcance

| Pregunta | Verdict |
|----------|---------|
| ¿Duplica REST hub a max-api? | No — consola dominio = client max-api (DOMAIN §5, feature 9 PO) |
| ¿Login a feature 9? | No — BFF `/api/auth/*` a feature 10 (coherent amb notes feature 9) |
| ¿Impersonate `token-bypass`? | Defer G-1 — alineat G-C1 §6 |
| ¿Manager hub vs usuari MAX? | Separats — RF-12/RN-30 admin_users; RF-17 people MAX (RN-14/15 independent) |
| ¿Package `hub` vs max-platform? | Patró brownfield features 5–9 — documentat §4 spec |
| ¿Criteris `feature_list.json`? | RF-1..RF-28 cobreixen acceptance id 10 |

## Hallazgos

| ID | Severidad | Hallazgo | Ubicación | Recomendación |
|----|-----------|----------|-----------|---------------|
| PO-S1 | INFO | RF-3 diu «si no existe» però legacy sempre fa `POST /people` (idempotent/create) | RF-3 vs `login.py` L24 | Implementació: paritat legacy (POST sempre o 404→POST); no canvi de domini |
| PO-S2 | INFO | RF-20 no especifica rol requerit per `GET /admin/maintenance/exceptions` (max-api) | RF-20 | Implementer: verificar paritat legacy / ACL max-api; documentar a manual smoke |
| PO-S3 | INFO | G-5 defer ruta `users.roles` (security MAX) — fora MVP | spec §7 G-5 | Acceptable; confirmar abans PRE si ops depèn de gestió `security` collection |
| PO-S4 | INFO | Estat spec encara `draft` (capçalera) | spec L4 | Editorial pre-`spec_ready`; no bloqueja coherència domini |
| PO-S5 | INFO | Token OAuth en `sessionStorage` accessible a JS — mateixa semàntica legacy `ng-hub-info` | spec §4 nota seguretat | OK paritat; «Remember me» defer G-3 |

## Preguntas al humano (si aplica)

1. **G-1 (impersonate):** Cal ruta `/:domain/impersonate/*` visible (501) o oculta al MVP abacus/enginyersbcn abans de PRE?
2. **G-5 (users.roles MAX):** La gestió de rols `security` (Manager MAX) és requisit PRE o acceptable post-MVP com al legacy parcial?

## Cambios requeridos (si aplica)

*(Cap — spec aprovat per coherència de domini.)*
