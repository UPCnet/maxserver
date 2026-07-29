# Spec — 13-migrate_ops_logging: Logs JSON + request_id → stdout → K8s → Elasticsearch

- **Feature id:** 13
- **Estado del spec:** spec_ready
- **Spec de proyecto:** [`../PROJECT.md`](../PROJECT.md)
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)
- **Dependencias:** features 5, 6, 9, 10 — despliegue K8s/PRE (SO); Elasticsearch corporativo.
- **Decisión SO (2026-07):** **no** ficheros de log en host para nginx/workers; **sí** JSON por **stdout/stderr** → Kubernetes → Elasticsearch.
- **Requisito negocio/ops:** poder reconstruir **toda la traza** de una petición de usuario (`request_id`) a través de nginx, max-api, max-auth, hub-api, max-realtime, max-workers, hub-client y respuesta en hub-admin.

## 1. Contexto y objetivo

Legacy (**everdell** + **chandler**): logs en ficheros (`nginx.max.{tenant}.*`, `maxbunny.log`, `conversations.log`, …) sin correlación entre servicios. Cuando ops pregunta *«¿qué hizo el usuario X con esta petición?»*, hay que cruzar manualmente muchas piezas.

**Stack nuevo:** SO exige JSON → stdout → ES. **No perdemos** la información que había en los ficheros legacy: cada “fichero” pasa a ser un **`log_channel`** filtrable en Kibana. Añadimos **`request_id`** end-to-end para una sola query de traza.

**Objetivos:**

1. Paridad de contenido con logs legacy (nginx por tenant/tipo, workers por dominio funcional).
2. Formato JSON en stdout (SO / K8s / ES).
3. **`request_id`** en cada línea de log de cada servicio del camino de una petición.
4. Excepciones 500 en **MongoDB** para Hub admin — producto, no pipeline SO.

## 2. Alcance

**Entra:**

| Área | Qué |
|------|-----|
| **Nginx** | JSON stdout: `tenant`, `route_kind`, `oauth_username`, **`request_id`** |
| **request_id** | Generación/propagación HTTP header + Redis/Celery + clientes |
| **Paquete compartido** | `packages/max-logging` — JSON formatter, middleware, context |
| **Servicios Python** | max-api, max-auth, hub-api, max-realtime, max-workers |
| **hub-client** | Propagar `X-Request-ID` en HTTP saliente |
| **hub-admin** | Interceptor Angular: header + mostrar en errores support |
| **Workers `log_channel`** | Paridad `max-workers.log`, `retries.log`, `conversations.log`, `push.log`, `syncacl.log` → JSON stdout |
| **Documentación** | `docs/ops-logging.md`: queries traza + equivalencias legacy |

**NO entra:**

- Ficheros/volúmenes de log nginx o workers en host
- logrotate host para logs de app
- Despliegue Elasticsearch / Filebeat (SO)
- OpenTelemetry / Jaeger (fase 2; MVP = `request_id` en logs)
- Logs persistidos del navegador max-ui (solo hub-admin interceptor HTTP)

## 3. Legacy — referencia y paridad

### 3.1 Ficheros legacy → campos Elasticsearch (sin perder logs)

| Fichero legacy | Contenido | Equivalente stack nuevo (Kibana) |
|----------------|-----------|--------------------------------|
| `nginx.max.{tenant}.access.log` | REST MAX | `tenant:{tenant} AND route_kind:max` |
| `nginx.stomp.{tenant}.access.log` | WS/STOMP | `tenant:{tenant} AND route_kind:stomp` |
| `nginx.hub.{tenant}.access.log` | Fallback Hub en vhost MAX | `tenant:{tenant} AND route_kind:hub` |
| `nginx.osiris*.access.log` | OAuth / bypass | `route_kind:oauth` / `oauth-bypass` |
| **`max-workers.log`** | Actividad general Celery | `service:max-workers AND log_channel:max-workers` |
| **`retries.log`** | Reintentos tareas | `service:max-workers AND log_channel:retries` |
| **`conversations.log`** | Persistencia mensajes chat | `service:max-workers AND log_channel:conversations` |
| **`push.log`** | Notificaciones FCM | `service:max-workers AND log_channel:push` |
| **`syncacl.log`** | Sync ACL Plone → MAX | `service:max-workers AND log_channel:syncacl` |
| `exceptions/*` | 500 MAX Hub admin | Mongo `max_{tenant}.exceptions` + `hub.exceptions` |

> **Importante:** los canales worker **no son ficheros** — son el campo JSON **`log_channel`** en stdout. Ops filtra en ES igual que antes hacía `tail conversations.log`.

### 3.2 Formato nginx — evolución legacy → JSON

**Legacy** (`config/templates/nginx/common-settings.conf.template`):

```nginx
log_format main '[$time_local] - $remote_addr - $body_bytes_sent '
  '$request_method "$request" $status "$http_x_oauth_username"';
```

**Nuevo** (`deploy/nginx/snippets/log-format-json.conf`):

```nginx
# $corr_id: X-Request-ID entrante o $request_id nginx (16 bytes hex, único por request)
map $http_x_request_id $corr_id {
    default $http_x_request_id;
    ""      $request_id;
}

log_format json_main escape=json '{'
  '"time":"$time_iso8601",'
  '"request_id":"$corr_id",'
  '"remote_addr":"$remote_addr",'
  '"body_bytes_sent":$body_bytes_sent,'
  '"request_method":"$request_method",'
  '"request_uri":"$request_uri",'
  '"status":$status,'
  '"oauth_username":"$http_x_oauth_username",'
  '"tenant":"$tenant",'
  '"route_kind":"$route_kind",'
  '"vhost":"$host",'
  '"upstream":"$upstream_addr",'
  '"request_time":$request_time,'
  '"http_user_agent":"$http_user_agent"'
'}';

access_log /dev/stdout json_main;
error_log  /dev/stderr warn;
```

**Proxy — propagar correlación** (`snippets/proxy-common.conf`):

```nginx
proxy_set_header X-Request-ID $corr_id;
```

### 3.3 Workers legacy — canales funcionales

`config/templates/maxbunny.ini.template`: loggers `bunny`, `requeues` + plugins `conversations`, `push`, `syncacl` → WatchedFileHandler a `var/log/`.

Stack nuevo: **mismos cinco canales**, salida JSON stdout, campo **`log_channel`**.

### 3.4 Gap actual max-platform

| Componente | Gap |
|------------|-----|
| Todos los servicios | Sin `request_id`, sin JSON estructurado |
| nginx | Sin access JSON, sin header `X-Request-ID` |
| max-workers | Solo `logging.getLogger(__name__)` texto; sin `log_channel` |
| Redis/Celery | Payload sin `request_id` |
| hub-client / hub-admin | Sin header correlación |

## 4. Diseño propuesto

**Harness package:** `infra` · **Implementación:** `max-platform` + paquetes listados.

### 4.1 Arquitectura stdout → ES

```
Cliente / hub-admin
    │  X-Request-ID (opcional entrante)
    ▼
nginx ──JSON stdout (request_id, tenant, route_kind)
    │  X-Request-ID
    ├──► max-api ──JSON stdout
    ├──► max-auth ──JSON stdout
    ├──► hub-api ──JSON stdout
    └──► max-realtime ──JSON stdout
              │  Redis publish { request_id, ... }
              ▼
         max-workers (Celery)
              │  JSON stdout log_channel=conversations|push|syncacl|retries|max-workers
              └──► HTTP max-api (X-Request-ID mismo)
```

### 4.2 Paquete compartido `packages/max-logging`

Dependencia Python común (editable en monorepo Compose):

| Módulo | Responsabilidad |
|--------|-----------------|
| `max_logging.json_formatter` | Una línea JSON por registro; campos §4.4 |
| `max_logging.context` | `contextvars`: `request_id`, `tenant`, `oauth_username` |
| `max_logging.middleware` | FastAPI/Starlette: leer/generar `X-Request-ID`, log access al final |
| `max_logging.celery_signals` | Propagar context a tasks; log retries en `log_channel:retries` |
| `max_logging.http_client` | Wrapper httpx: inyectar `X-Request-ID` |

Env común: `LOG_FORMAT=json`, `LOG_LEVEL=info`.

### 4.3 request_id — reglas de propagación

**Header HTTP:** `X-Request-ID` (estándar de facto). Si el cliente envía valor no vacío, **conservarlo**; si no, generar UUID v4 (apps) o `$request_id` nginx (edge).

| Pieza | Comportamiento |
|-------|----------------|
| **nginx** | `$corr_id` → log JSON + `proxy_set_header X-Request-ID` |
| **max-api, max-auth, hub-api** | Middleware: bind context; access log JSON con `request_id`, `tenant`, `duration_ms`, `status` |
| **max-realtime** | WS handshake: leer header; guardar en sesión; incluir en cada `publish_*` Redis |
| **Redis envelope** | Campo top-level `request_id` en JSON publicado (chat, activity, syncacl) |
| **max-workers** | `redis_listener` extrae `request_id` del payload → context Celery; tasks loguean mismo id |
| **Celery retry** | Log en **`log_channel:retries`** con `request_id`, `task`, `tenant`, `attempt`, `error` |
| **hub-api → workers** | POST syncacl: generar/propagar `request_id` en body Redis |
| **max-workers → max-api** | httpx client con header `X-Request-ID` del context |
| **hub-client** | `HubClient(..., request_id=...)` o param por llamada → header |
| **hub-admin** | `HttpInterceptor`: UUID por request si falta; opcional mostrar en toast error |

**Tareas async sin HTTP padre** (p. ej. cron): generar `request_id` nuevo; campo `parent_request_id: null`.

**Query traza ops (caso de uso principal):**

```
request_id:"a1b2c3d4-e5f6-7890-abcd-ef1234567890"
```

Ordenar por `time` asc → ver: nginx → max-api → max-realtime → workers/conversations → workers/push → max-api callback.

**Query usuario + ventana temporal** (cuando no tienen request_id):

```
oauth_username:"jdoe" AND tenant:"abacus" AND @timestamp:[now-1h TO now]
```

### 4.4 Esquema JSON común (apps + workers)

Campos en **toda** línea de log aplicación:

| Campo | Tipo | Obligatorio | Descripción |
|-------|------|-------------|-------------|
| `time` | string ISO8601 UTC | sí | timestamp |
| `level` | string | sí | DEBUG…CRITICAL |
| `service` | string | sí | `max-api`, `max-auth`, `hub-api`, `max-realtime`, `max-workers` |
| **`request_id`** | string | sí* | correlación (*generar si async huérfano) |
| `tenant` | string | si aplica | instancia MAX |
| `oauth_username` | string | si aplica | usuario auditado |
| **`log_channel`** | string | workers sí | ver §4.5 |
| `task` | string | workers | nombre Celery |
| `message` | string | sí | human-readable |
| `logger` | string | recomendado | módulo Python |
| `duration_ms` | number | HTTP middleware | latencia |
| `status` | number | HTTP middleware | código respuesta |
| `error` | string | ERROR | resumen excepción (no stack multiline suelto) |

**Ejemplo nginx:**

```json
{"time":"2026-07-22T10:15:30+02:00","request_id":"7f3a9c2e1b004d8890a1c2d3e4f56789","remote_addr":"10.0.1.5","body_bytes_sent":842,"request_method":"GET","request_uri":"/abacus/people/jdoe/activities","status":200,"oauth_username":"jdoe","tenant":"abacus","route_kind":"max","vhost":"max.upcnet.es","upstream":"10.0.2.3:8000","request_time":0.042}
```

**Ejemplo worker conversations:**

```json
{"time":"2026-07-22T10:15:31.050Z","level":"INFO","service":"max-workers","request_id":"7f3a9c2e1b004d8890a1c2d3e4f56789","tenant":"abacus","log_channel":"conversations","task":"tasks.conversations.persist_message","message":"message persisted","conv_id":"507f1f77bcf86cd799439011","logger":"max_workers.tasks.conversations"}
```

**Ejemplo worker retries:**

```json
{"time":"2026-07-22T10:15:32.100Z","level":"WARN","service":"max-workers","request_id":"7f3a9c2e1b004d8890a1c2d3e4f56789","tenant":"abacus","log_channel":"retries","task":"tasks.push.notify_chat","message":"retry scheduled","attempt":2,"error":"HTTP 503 from max-api","logger":"max_workers.celery_signals"}
```

### 4.5 Workers — cinco canales (`log_channel`)

Implementar en `max_workers/logging_config.py` usando `max-logging` — **un StreamHandler JSON**, canal vía campo en el record (no WatchedFileHandler).

| `log_channel` | Logger Python | Eventos típicos | Paridad legacy |
|---------------|---------------|-----------------|----------------|
| **`max-workers`** | `max_workers` (root) | arranque Celery, redis listener subscribe, health, errores no clasificados | `max-workers.log` |
| **`retries`** | `max_workers.retries` | Celery `task_retry`, backoff, max_retries exceeded | `requeues.log` |
| **`conversations`** | `max_workers.conversations` | `persist_message`, inbox publish, ack | `conversations.log` |
| **`push`** | `max_workers.push` | `notify_chat`, `notify_activity`, FCM send/skip | `push.log` |
| **`syncacl`** | `max_workers.syncacl` | `process_acl` subscribe/grant/revoke | `syncacl.log` |

Cada task Celery (`persist_message`, `notify_chat`, …) **debe** emitir al menos un log INFO al canal correspondiente con `request_id`, `tenant`, `task`.

`docker-entrypoint.sh`: configurar logging antes de uvicorn health + Celery worker.

### 4.6 Nginx — tenant y route_kind

Sin cambio respecto a versión anterior: `set $tenant` / `set $route_kind` por location en `conf.d/*.conf` (§3.2 + mapas max/stomp/hub/oauth/oauth-bypass/hub-api).

### 4.7 Cambios por paquete

| Paquete | Cambios |
|---------|---------|
| **max-platform** | nginx snippets, `packages/max-logging`, compose env, smoke script, docs |
| **max-api** | depend `max-logging`, middleware, `request_id` en `redis_events` publish |
| **max-auth** | middleware, JSON stdout |
| **hub-api** | middleware, syncacl publish con `request_id` |
| **max-realtime** | middleware/handshake, `request_id` en `redis_bus.publish_*` |
| **max-workers** | logging_config 5 canales, celery signals retries, httpx header |
| **hub-client** | optional `request_id` en `client.py` / `info.py` |
| **hub-admin** | `HttpInterceptor` + tests |

### 4.8 Excepciones Hub admin (MongoDB)

Writer `exception_reporter.py` + store `exception_mongo.py`. Documentos en:

- **max-api:** `max_{tenant}.exceptions`
- **hub-api:** `{hub_db}.exceptions`

Campos: `_id` (hash SHA1), `time`, `matched_route`, `request_id`, `raw_request`, `traceback`, `created_at`. API maintenance / Hub `/api/exceptions` sin cambio funcional. **Sin PVC** de excepciones.

### 4.9 Documentación ops (`docs/ops-logging.md`)

1. **Trazas:** query por `request_id`; ejemplo flujo chat completo.
2. **Paridad legacy:** tabla §3.1.
3. **Workers:** tabla §4.5 con filtros Kibana por `log_channel`.
4. **Local:** `docker compose logs max-workers | jq 'select(.log_channel=="conversations")'`
5. **Support hub-admin:** copiar `request_id` del error al ticket.

## 5. Requisitos funcionales

- **RF-1** — Nginx JSON stdout con `tenant`, `route_kind`, campos legacy §3.2 y **`request_id`**.
- **RF-2** — nginx propaga **`X-Request-ID`** a todos los upstreams.
- **RF-3** — Paquete `max-logging` compartido por servicios Python listados §4.7.
- **RF-4** — Toda línea log app incluye **`request_id`** (generado si falta).
- **RF-5** — Redis/Celery: payload incluye `request_id`; workers lo heredan.
- **RF-6** — Workers: cinco **`log_channel`** §4.5 con paridad contenido legacy.
- **RF-7** — Retries Celery loguean en **`log_channel:retries`** con `attempt` y `error`.
- **RF-8** — max-workers HTTP → max-api reenvía **`X-Request-ID`**.
- **RF-9** — hub-client y hub-admin propagan header.
- **RF-10** — Sin volúmenes log nginx/workers; excepciones Hub en MongoDB.
- **RF-11** — Writer excepciones incluye `request_id` cuando exista.
- **RF-12** — `docs/ops-logging.md` con queries traza + equivalencias legacy.
- **RF-13** — `./init.sh` verde; `scripts/smoke-logging.sh` valida JSON + misma `request_id` en nginx y max-api.

## 6. Plan de tests

| RF | Automatizado | Smoke |
|----|--------------|-------|
| RF-1, RF-2 | nginx `-T` + smoke jq | PRE kubectl logs nginx |
| RF-3, RF-4 | pytest max-logging | — |
| RF-5..RF-8 | pytest tasks + redis_listener mock | enviar chat → misma request_id en conversations+push logs |
| RF-9 | hub-client + hub-admin unit | interceptor header |
| RF-10 | compose sin log volumes | — |
| RF-11 | pytest exception_reporter | — |
| RF-13 | smoke-logging.sh | curl con `X-Request-ID: test-trace-1` |

**Smoke traza (`scripts/smoke-logging.sh`):**

1. `RID=test-$(uuidgen)`; `curl -H "X-Request-ID: $RID" http://localhost:8880/abacus/info`
2. Assert nginx log contiene `"request_id":"$RID"`
3. Assert max-api log contiene mismo `request_id`
4. (Opcional E2E chat) mismo `RID` en `log_channel:conversations`

## 7. Criterios de aceptación

- [ ] JSON stdout nginx + apps; **`request_id`** en todos los servicios del camino HTTP.
- [ ] Propagación Redis/Celery/httpx verificada en smoke chat o test integración.
- [ ] Workers: **`log_channel`** max-workers, retries, conversations, push, syncacl — paridad §3.1.
- [ ] hub-client + hub-admin propagan `X-Request-ID`.
- [ ] Excepciones Hub Mongo + request_id en documento.
- [ ] `docs/ops-logging.md` con query traza única.
- [ ] `./init.sh` verde.

## 8. Integración legacy

| Legacy | Moderno |
|--------|---------|
| Múltiples ficheros nginx | `tenant` + `route_kind` + ES |
| 5 ficheros worker | 5 valores `log_channel` |
| Sin correlación | **`request_id`** cross-service |
| `maxbunny` naming | **`max-workers`** channel |

## 9. Seguridad (guard)

- No loguear `Authorization`, body `/token`, passwords.
- `request_id` + `oauth_username` en ES: restringir acceso índice (ops/support).
- Stack traces: una línea JSON con campo `error`; evitar multiline no parseable (SO collector).

## 10. Riesgos / preguntas abiertas

- [ ] SO: nombre campo ES — ¿`request_id` o `@timestamp` + alias corporativo?
- [ ] WS larga duración: ¿mismo `request_id` toda la sesión o por mensaje STOMP? **MVP:** por sesión WS (handshake); sub-eventos heredan.
- [ ] hub-admin SSR/build estático: interceptor solo en llamadas HTTP al hub-api/max-api.

## 11. Referencias

- `maxserver/config/templates/nginx/common-settings.conf.template`
- `maxserver/config/templates/maxbunny.ini.template`
- `max-platform/packages/max-workers/src/max_workers/redis_listener.py`
- `max-platform/deploy/nginx/snippets/proxy-common.conf`
- `specs/migrate_workers/spec.md` RF-9
