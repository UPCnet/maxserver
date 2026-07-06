# Discovery — buildout & infraestructura

**Data:** 2026-06-22 · **Mode:** read-only · **Feature:** `discovery_map`

## Resum

**maxserver** és el buildout de desplegament del stack MAX. Config principal dev: **`devel-new.cfg`** (Mongo + Rabbit + nginx en Docker).

### Topologia producció (mapatge operatiu)

```
                    ┌─────────────────────────────────────┐
                    │  Docker (infra compartida)           │
                    │  MongoDB 5.0.32 (mongodbmax)         │
                    │  RabbitMQ (rabbitmax) :5672,:15674   │
                    └──────────────┬──────────────────────┘
                                   │
         ┌─────────────────────────┼─────────────────────────┐
         ▼                         ▼                         ▼
┌─────────────────┐    ┌──────────────────────┐    ┌─────────────────┐
│ everdell        │    │ nginx (everdell)      │    │ chandler        │
│ max-only        │    │ max.upcnet.es         │    │ bunny-only      │
│ osiris-only     │    │ oauth.upcnet.es       │    │ maxbunny+maxtweety│
│ ulearnhub-only  │    └──────────────────────┘    └─────────────────┘
└─────────────────┘
```

Hostnames everdell/chandler **no apareixen al repo** — mapatge inferit de cfgs producció + diagrama operatiu.

---

## Paquets actius vs quarantena

### Actius (devel-new / producció)

| Paquet | Rol | Cfg |
|--------|-----|-----|
| max | API Pyramid | max-only.cfg |
| osiris | OAuth | osiris-only.cfg |
| ulearnhub | Hub | ulearnhub-only.cfg |
| maxbunny | Workers Rabbit | bunny-only.cfg (prod chandler), maxbunny-only.cfg (dev) |
| maxtweety | Twitter worker | bunny-only.cfg (prod chandler, junt amb maxbunny) |
| maxscripts, maxutils, maxclient, hubclient | Biblioteques | transitiu |
| maxcarrot | AMQP lib | transitiu |
| max.ui5.js | Widget | vendored a ulearnhub |
| ushare | App mòbil | repo separat a src/ |
| rabbitmax | Broker Docker nou | **no wired buildout encara** |

### Quarantena (no utilitzats)

| Paquet | Motiu |
|--------|-------|
| **bigmax** | Router multi-instància legacy |
| **gummanager.libs** | Generador entorns antic |
| **max.ui.js** | Widget v4 superseded |
| **utalk-python-client** | Substituït per maxtweety |
| **rabbitmq_auth_backend_max** | Plugin Rabbit 3.3.5 legacy |
| **rabbitmq-stomp** | Plugin custom legacy |

---

## Config dev (`customizeme.cfg`)

| Setting | Valor |
|---------|-------|
| Instància | `demoupcnet` → DB `max_demoupcnet` |
| Hosts | max.local, oauth.local, hub.local |
| Ports | max 6543, osiris 6545, ulearnhub 6546 |
| Mongo | mongodb://localhost:27017 |
| Rabbit | admin/rabbitmq@localhost |

Docker nginx (`docker/nginx/`) proxy:
- `/demoupcnet/ws` → Rabbit web-stomp :15674
- API → max :6543
- OAuth → osiris :6545
- Hub → ulearnhub :6546

---

## Inconsistències conegudes

1. Buildout Mongo **2.6.10** vs Docker prod **5.0.32**
2. Buildout Rabbit **3.3.5** vs **rabbitmax** Docker
3. Supervisor drift: customizeme gunicorn vs template chaussette
4. `etc/supervisor.conf` local desalineat amb devel-new
5. Stack Python 2.7 / Pyramid 1.5 — antic
6. No hi ha docker-compose al repo per mongo/rabbit

---

## Checklist migració (sense perdre MongoDB)

### Pre-migració
- [ ] Inventariar instàncies → DBs `max_<name>` + `osiris_<name>`
- [ ] Exportar usuaris auth Mongo (`mongoauth.cfg`)
- [ ] Documentar mapping nginx vhost → instància

### MongoDB
- [ ] `mongodump --db max_<instance>` per cada instància
- [ ] `mongodump --db osiris_<instance>` per tokens OAuth
- [ ] Verificar restore a contenidor staging Mongo 5.0.32
- [ ] Actualitzar `mongoauth.cfg` + URLs al nou host
- [ ] Aplicar indexes (`bin/max.mongoindexes` o startup app)
- [ ] Migrar fitxers: `var/avatars`, `var/repository`

### Stack aplicació
- [ ] Bootstrap `devel-new.cfg` al nou entorn
- [ ] Docker Mongo 5.0.32 + Rabbit (rabbitmax) + nginx
- [ ] `./bin/supervisord` — verificar max, osiris, ulearnhub
- [ ] `./bin/max.rabbit` post-restore Mongo
- [ ] Smoke: OAuth, `/info`, widget, push

### Workers (chandler)
- [ ] maxbunny apuntant al nou Rabbit (no localhost)
- [ ] Firebase service account accessible per push
- [ ] maxtweety si Twitter actiu

### Cutover
- [ ] Mantenir mongodump fins smoke tests OK
- [ ] Mateix `osiris.jwt.secret` o planificar re-login massiu
