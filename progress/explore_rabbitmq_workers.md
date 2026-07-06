# Discovery — RabbitMQ & workers

**Data:** 2026-06-22 · **Mode:** read-only · **Feature:** `discovery_map`

## Resum

Pipeline de missatgeria **AMQP-first** (maxcarrot + maxbunny), amb **STOMP/WebSocket** per clients realtime (widget xat, uTalk). MongoDB alimenta topologia Rabbit via `./bin/max.rabbit`. Push via Firebase FCM a maxbunny.

| Paquet | Rol | Estat |
|--------|-----|-------|
| **maxcarrot** | Biblioteca AMQP; exchanges/queues/bindings | **ACTIU** |
| **maxbunny** | Consumers AMQP multiprocess | **ACTIU** |
| **maxtweety** | Twitter streaming → exchange `twitter` | **ACTIU** (opcional) |
| **rabbitmax** | RabbitMQ upstream + Docker (Erlang 24.x) | **NOU** — no wired a buildout |
| **rabbitmq_auth_backend_max** | Plugin Erlang OAuth STOMP | **LEGACY** |
| **rabbitmq-stomp** | Plugin STOMP custom 3.3.5 | **LEGACY** |

**chandler.upc.edu:** workers maxbunny + maxtweety via **`bunny-only.cfg`** (cfg real producció; `talk-only.cfg` és legacy dev amb Rabbit embebido).

---

## Plugins maxbunny

| Plugin | Queue | Acció |
|--------|-------|-------|
| `conversations` | `messages` | STOMP chat → MAX REST POST |
| `push` | `push` | Push Firebase FCM |
| `tweety` | `twitter` | Tweets → activitats MAX |
| `syncacl` | `syncacl` | uLearn Hub ACL → MAX subscriptions |

Default dev: `conversations,push,tweety,syncacl` (`customizeme.cfg`)

---

## Exchanges i cues (maxcarrot)

| Exchange | Tipus | Propòsit |
|----------|-------|----------|
| `conversations` | topic | Routing xat |
| `activity` | topic | Notificacions push per context |
| `twitter` | fanout | Tweets entrants |
| `syncacl` | fanout | ACL sync des d'ulearnhub |
| `{username}.publish` | topic | Publicació per usuari (STOMP) |
| `{username}.subscribe` | fanout | Subscripció per usuari (STOMP) |

| Queue | Bound to |
|-------|----------|
| `messages` | `conversations` (*.messages) |
| `push` | `conversations` + `activity` |
| `twitter` | `twitter` |
| `syncacl` | `syncacl` |
| `tweety_restart` | default (routing key `tweety_restart`) |

---

## STOMP / WebSocket

- Clients: widget max.ui5.js (xat), uTalk mobile
- URL pública: `{max_url}/stomp` o `/ws` → nginx → Rabbit web-stomp **:15674**
- Auth STOMP: `login={domain}:{username}`, `passcode=OAuth token` (via plugin legacy)
- Activity stream del widget: **REST**, no STOMP

---

## Flux de dades

```mermaid
flowchart LR
  Client[Widget/Mobile STOMP] -->|WS :15674| RMQ[RabbitMQ Docker]
  MAX[MAX API] -->|maxcarrot publish| RMQ
  MAX --> Mongo[(MongoDB)]
  MaxRabbit[max.rabbit script] -->|declare/bind from Mongo| RMQ
  RMQ --> Bunny[maxbunny chandler]
  Bunny -->|REST| MAX
  Bunny -->|FCM| Push[Firebase]
  Tweety[maxtweety] -->|twitter fanout| RMQ
  Hub[ulearnhub syncacl] -->|syncacl fanout| RMQ
```

---

## Migració RabbitMQ

1. Desplegar **rabbitmax** (o RabbitMQ 3.12+) amb plugins stock: `rabbitmq_stomp`, `rabbitmq_web_stomp`, `rabbitmq_management`
2. Decidir auth STOMP: portar plugin custom o OAuth2 RabbitMQ
3. Actualitzar `config/common.ini` → nou broker AMQP
4. Executar **`./bin/max.rabbit`** contra Mongo prod per declarar topologia
5. Redirigir nginx `/stomp` / `/ws` al nou web-stomp
6. Redirigir workers chandler al nou broker
7. Risc: Python 2.7 + pika 0.9 / rabbitpy — upgrade runtime separat del broker
