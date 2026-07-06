# max-platform — Repos GitLab (stack modern)

> **Decisió (2026-06-26):** el stack nou viu en **repos GitLab separats**.
> **maxserver** (aquest repo) queda com a legacy brownfield: buildout Py2.7, specs de migració, contracte v3 de referència.

## Mapa GitLab


| Repo GitLab      | Rol                                                                        | Feature harness | Stack                                                     |
| ---------------- | -------------------------------------------------------------------------- | --------------- | --------------------------------------------------------- |
| **max-platform** | Orquestració: Docker Compose, nginx, contract tests v3, CI, deploy PRE/PRO | — (meta)        | Compose + scripts                                         |
| **max-api**      | REST MAX v3 (FastAPI)                                                      | 5               | Python 3.12                                               |
| **max-auth**     | OAuth Osiris-compatible (`/token`, `/checktoken`, `/revoke`)               | 5               | Python 3.12                                               |
| **hub-api**      | Hub `GET /info` + admin API (seed 12 dominis)                              | 5               | Python 3.12 + Angular 20 (admin UI repo opcional després) |
| **max-realtime** | WebSocket gateway (STOMP shim + OAuth)                                     | 4               | Python 3.12                                               |
| **max-workers**  | Celery: conversations, push, syncacl, tweety                               | 6               | Python 3.12 + Celery 5                                    |


**No es creen repos nous** per: `max.ui5.js`, `ushare` (clients existents), `maxserver` (legacy).

## Relació entre repos

```
max-platform/                    ← clona aquest per desenvolupar
├── docker-compose.yml           # enllaça serveis dels 5 paquets
├── docker-compose.override.yml  # dev local
├── deploy/
│   ├── nginx/                   # paths /{instance}/, oauth, hub
│   └── env/                     # templates PRE/PRO
├── tests/
│   └── contract/v3/             # golden tests vs max.beta.upcnet.es
├── scripts/
│   ├── clone-all.sh             # clona repos a packages/ (buildout-style)
│   └── setup-venv.sh
├── packages/                    # gitignored — clones independents
│   └── README.md
└── README.md

max-api/ … max-workers/          ← repos GitLab; clonats a packages/ per clone-all.sh
```

### Model buildout (sense submodules)

Com `maxserver` (`mr.developer` + `[sources]` + `src/` gitignored): repos separats, clonats localment. max-platform **no** apunta commits.

```bash
git clone -b develop git@gitlab.upc.edu:pyteam/max-platform.git ~/Development/Plone/max-platform
cd max-platform
./scripts/clone-all.sh
docker compose up --build
```

Commit/push des de `packages/max-auth/`, etc. — max-platform no es posa vermell.

## Contingut mínim per repo (Fase A)

### max-platform

- [ ] `docker-compose.yml`: mongo, redis, nginx, max-api, max-auth, hub-api, max-realtime, max-workers
- [ ] `tests/contract/v3/` — pytest contra referència legacy
- [ ] `README.md` — enllaços als 5 repos + ordre d'arrancada
- [ ] `.env.example` — `MONGO_URL`, `REDIS_URL`, secrets placeholder
- [ ] CI: pipeline que clona paquets (`clone-all.sh`) i executa contract tests

### max-api

- [ ] FastAPI skeleton multi-tenant (`/{instance}/…` o header virtual host)
- [ ] `GET /info`, health check
- [ ] Dockerfile + `pyproject.toml` (uv/poetry)
- [ ] Tests unitaris mínims
- [ ] Spec: `specs/migrate_apps/spec.md` (referència des de maxserver)

### max-auth

- [ ] `/token`, `/checktoken`, `/revoke` compatible Osiris
- [ ] Mongo `osiris_{tenant}` — mateix schema tokens
- [ ] Tests checktoken scope `widgetcli`

### hub-api

- [ ] `GET /info` — JSON compatible prod ([hub.ulearn.upcnet.es/info](https://hub.ulearn.upcnet.es/info))
- [ ] Seed des de everdell JSON (12 dominis actius)
- [ ] Admin UI Angular 20 — fase posterior dins mateix repo o `hub-admin/` subcarpeta

### max-realtime

- [ ] STOMP-over-WebSocket shim (feature 4 spec)
- [ ] OAuth al CONNECT (checktoken)
- [ ] Redis publish/subscribe

### max-workers

- [ ] Celery app + tasks: conversations, push, syncacl
- [ ] `instances.ini` / env per tenant
- [ ] Firebase `firebase_file_path` (push)
- [ ] maxtweety — profile opcional `tweety`

## Ordre d'implementació (Fases decision doc)


| Fase  | Què                       | Repos                                | Dades                                 |
| ----- | ------------------------- | ------------------------------------ | ------------------------------------- |
| **A** | Skeleton + contract tests | platform + max-api + max-auth        | Mongo buit                            |
| **B** | Paritat funcional         | + hub-api, max-realtime, max-workers | Mongo buit / fixture                  |
| **C** | Validació PRE             | platform deploy PRE                  | Restore Mongo PRE (feature 3 dry-run) |
| **D** | Cutover PRO               | ops + nginx                          | mongodump PRO (feature 3)             |


**No cal esperar feature 3 ops** per començar Fase A.

## Enllaç amb maxserver (legacy)


| Recurs legacy (maxserver)     | Ús stack nou                                                  |
| ----------------------------- | ------------------------------------------------------------- |
| `specs/migrate_*.md`          | Specs font de veritat                                         |
| `specs/DOMAIN.md`             | Regles RN-*                                                   |
| `src/max/max/tests/`          | Referència comportament API                                   |
| `config/templates/*.template` | Mapping config keys                                           |
| `./bin/test` (727 tests)      | Baseline legacy — no substituït, complementat per contract v3 |


## Harness

- **maxserver:** brownfield harness (specs, ratchet Py2.7) — no afegir codi Py3 aquí.
- **max-platform:** adoptar harness greenfield quan el repo existeixi (`adopt-harness.sh` o copiar arnés mínim).
- Features 5/4/6 `package` del `feature_list.json` legacy apunten a capes lògiques; implementació = repos GitLab anteriors.

## Checklist creació GitLab

1. [ ] Crear grup/projectes: `max-platform`, `max-api`, `max-auth`, `hub-api`, `max-realtime`, `max-workers`
2. [ ] README inicial a cada repo (1 paràgraf + enllaç `docs/max-platform-repos.md` a maxserver)
3. [x] max-platform: scaffold compose + clone-all + contract tests
4. [ ] max-api + max-auth: skeleton Fase A
5. [ ] CI bàsic (lint + test) per repo
6. [ ] Documentar URLs GitLab reals a sota (substituir placeholder)

### URLs GitLab (omplir després de crear)


| Repo         | URL                                                                       |
| ------------ | ------------------------------------------------------------------------- |
| max-platform | git@gitlab.upc.edu:pyteam/max-platform.git                                |
| max-api      | git@gitlab.upc.edu:pyteam/max-api.git                                     |
| max-auth     | *[git@gitlab.upc.edu](mailto:git@gitlab.upc.edu):pyteam/max-auth.git*     |
| hub-api      | *[git@gitlab.upc.edu](mailto:git@gitlab.upc.edu):pyteam/hub-api.git*      |
| max-realtime | *[git@gitlab.upc.edu](mailto:git@gitlab.upc.edu):pyteam/max-realtime.git* |
| max-workers  | git@gitlab.upc.edu:pyteam/max-workers.git                                 |


