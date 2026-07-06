# Manual — feature 5 `migrate_apps_plan` (local abacus)

## Prerrequisitos

- Mongo abacus restaurado (`max_abacus` + `osiris_abacus` en `:27018`)
- Stack: `cd max-platform && docker compose up -d --build max-api max-auth`
- Password LDAP real en `.env` (`MAX_TEST_PASSWORD` para pytest)

## OAuth — verificado (2026-07-02)

```bash
curl -X POST "http://localhost:8080/abacus/token" \
  -d "username=ulearn.user1&password=<LDAP>&scope=widgetcli&grant_type=password"
```

## Postman — verificado

1. Importar [`docs/postman/max-abacus-local.postman_collection.json`](../docs/postman/max-abacus-local.postman_collection.json)
2. Collection variables → `password` = LDAP del usuario de prueba
3. Ejecutar carpetas **2 — OAuth** y **3 — max-api** → **11/11 OK**

## Contract tests

```bash
cd max-platform
export MAX_TEST_PASSWORD='<LDAP>'
pytest tests/contract/v3/test_phase_c_abacus.py -v
```

Incluye upload PNG + GET thumb (max-api 0.4.0).

## Widget max.ui5.js — lectura + escritura OK (2026-07-02)

```bash
cd max-platform/config
python3 -m http.server 9000
# http://localhost:9000/widget-test-local.html?user=ulearn.user1
```

**Qué funciona**

- Login LDAP → OAuth token
- Timeline + paginación + filtros sortBy
- **Publicar** nota (timeline o comunitat con permiso write)
- **Like / unlike**, **comentar**, **borrar** actividad/comentario propios
- **Favoritos** (estrella) + filtro `favorites=true`
- **Destacada** (`flagged`) — botón en timeline solo en patch local de test

**Verificado manualmente**

| Acción | Estado |
|--------|--------|
| Adjuntar archivo/imagen | ✅ OK — preview, upload, thumbnail, auto-refresh timeline |
| Avatars | placeholder SVG |
| Búsqueda `#hashtag` | eliminado — maxtweety no migra |

**Notas técnicas widget**

- Usar `maxuiactivity.js` patcheado en `config/` (no `.min.js` si hay parches locales)
- Stub `MaxConversations` en la página de test
- `disableConversations: true`, `activitySource: 'timeline'`
- CORS `*` en `.env`
- Volume Docker `max_files:/data/max-files` para blobs upload

## Accesibilidad — verificación manual (teclado / SR)

1. Abrir `widget-test-local.html` con lector de pantalla (VoiceOver/NVDA).
2. **Preview upload:** Tab hasta input imagen/fichero → seleccionar archivo → comprobar anuncio en `#preview` (`aria-live="polite"`).
3. **Cancelar preview:** Tab hasta botón «×» → Enter → preview vacío; inputs re-habilitados.
4. **Error 50 MB:** archivo grande → mensaje en catalán con `role="alert"` (no `alert()`).
5. **Publicar:** tras post exitoso → `#timeline-status` anuncia «Línia de temps actualitzada».
6. **Solo teclado:** timeline scroll, like y comentario sin ratón.

## Checklist cierre feature 5 (pendiente)

- [x] Widget renderiza timeline con actividades reales
- [x] Postman flujo completo OK
- [x] pytest `test_phase_c_abacus.py` verde (requiere `MAX_TEST_PASSWORD`)
- [x] Paginación timeline (`before`/`after`)
- [x] Filtros `sortBy`
- [x] Endpoints favorites / flag
- [x] Upload file/image — widget manual OK
- [ ] Nginx PRE smoke — `max-platform/deploy/nginx/` + `./scripts/smoke-nginx.sh`
- [ ] reviewer + po/guard + `./init.sh`
