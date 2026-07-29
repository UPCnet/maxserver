# Manual — Feature 12 migrate_widget_ui (F1)

> Smoke xat React v6 — complementa `progress/manual_chat_widget_local.md` (legacy).

## Prerequisits

1. Stack local max-platform en marxa (mongo, redis, max-auth, max-api, max-realtime, max-workers, nginx).
2. OAuth abacus: `ulearn.user1` / `UUser1`.
3. Build widget nou:
   ```bash
   cd max-platform/packages/max-ui && npm install && npm run build
   ```
4. Nginx ja monta `packages/max-ui/builds/6.0.0` (docker-compose).

## Dev Vite (sense nginx)

```bash
cd max-platform/packages/max-ui
npm run dev
# http://localhost:5173 — OAuth via /dev-auth/abacus (proxy → max-auth :8080)
```

## Embed IIFE (paritat test page)

```html
<link rel="stylesheet" href="/abacus/build/maxuichat.min.css">
<script src="/abacus/build/maxuichat.min.js"></script>
<div id="max-chat"></div>
<script>
  MaxUIChat.mount(document.getElementById('max-chat'), {
    maxServerURL: 'http://localhost:8880/abacus',
    maxTalkURL: 'ws://localhost:8880/abacus/ws',
    oAuthToken: '<token>',
    username: 'ulearn.user1',
    domain: 'abacus',
    language: 'ca'
  });
</script>
```

## Proves F1

### M-9 {#m-9}

| Pas | Esperat |
|-----|---------|
| Obrir widget (dev o embed) | Capçalera «Missatges ràpids» + botó +; llista compacta converses |

### M-10 {#m-10}

| Pas | Esperat |
|-----|---------|
| Segon usuari envia missatge STOMP | Badge morat a llista + missatge al fil sense refresh (C-1, C-2) |

### M-11 {#m-11}

| Pas | Esperat |
|-----|---------|
| Clic conversa | Historial REST + composer fixat a baix (C-4) |
| Enviar text | Missatge apareix al fil |

### M-12 {#m-12}

| Pas | Esperat |
|-----|---------|
| Enviar només imatge | 201 + preview (C-3b) — **pendent verificació manual** |

### M-13 {#m-13}

| Pas | Esperat |
|-----|---------|
| Modal + → crear 1:1 o grup | Conversa nova a llista (C-5) |

### M-15 {#m-15}

| Pas | Esperat |
|-----|---------|
| Delete conversa (altre user) | Desapareix de llista temps real (C-6) |

## Fora abast F1

- M-14 modal owner rename (C-12)
- M-1..M-8 Activity Stream
- M-17 Compartir

## Automatitzat

```bash
cd max-platform/packages/max-ui && npm run test
```

7 tests `messaging.test.ts` — pack/unpack bindings STOMP.
