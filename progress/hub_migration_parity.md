# Hub migration parity — cierre sesión

## Hecho

### max-api — searchParams / filtros
- `search_params.py`: `date_filter_parser`, `normalize_tag_values`, constantes modifiers
- Activity streams: `activity_params`, `activity_query`, routers `activities`, `people`, `contexts`
- `GET /people`: paginación `before`/`after` por `username`, `twitter_enabled`
- `GET /conversations/active`: `date_filter`

### max-api — Manager ACL conversaciones
- `is_manager` en `update_conversation_display_name`, `delete_conversation`, `transfer_conversation_ownership`, `add/remove_participant`
- Routers `conversations.py` pasan `acl["is_manager"]` en todas las operaciones de escritura

### max-api — GET /info/settings
- Ruta `/{instance}/info/settings` con ACL Manager o restricted user
- Entrada `info_settings` en catálogo legacy (`Management`)

### Catálogo hub (modifiers deliberados)
- `users GET`: `USERS_GET_MODIFIER_KEYS` (stream + `username` + `twitter_enabled`)
- Activity streams: 12 modifiers en catálogo

### Tests
- `test_search_params_parity.py`, `test_info_settings.py`, `test_conversation_manager_acl.py`
- `test_info_api.py` actualizado
- **169 passed** en `packages/max-api/tests`

### nginx
- `scripts/smoke-nginx.sh`: comprueba `/{instance}/info/api`

### Fix colateral
- Import `CreateActivityPayload` en `people.py` (bug preexistente)

## Cambio deliberado vs hub legacy (avisar al equipo)
El tester nuevo muestra **todos** los query params que max-api acepta en Modifiers, no solo los 5 del AngularJS legacy (`limit/sort/priority/before/after`).

## Pendiente manual
- `./scripts/smoke-nginx.sh` con docker nginx en marcha
- `npm run build` hub-admin en entorno local (abort en sandbox CI)
- Restart docker max-api tras deploy

## HEAD / X-totalItems (sesión posterior)
- `GET+HEAD` en listados: activities, comments, user activities/comments, context activities/comments/authors, timeline authors, messages, conversations/active
- Respuesta HEAD: cuerpo vacío + cabecera `X-totalItems`
- ACL legacy: HEAD permitido a cualquier autenticado en `/activities`, `/activities/comments`, `/messages` (GET sigue requiriendo Manager)
- Catálogo hub: `LEGACY_EXPECTED_METHODS` actualizado; modifiers de GET copiados a HEAD
- Tests: `test_activity_stats.py` + ampliación `test_global_activities.py`
