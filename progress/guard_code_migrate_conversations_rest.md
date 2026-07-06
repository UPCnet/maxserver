# Guard (code) — feature 8 `migrate_conversations_rest_plan`

**Veredicto:** APPROVED

## Resumen

La implementació max-api replica el model ACL legacy aprovat al `guard_spec`: separació OAuth invocador vs `{username}` del path per leave/kick, delete només `_owner`, i protecció IDOR a `GET /people/{u}/conversations/{id}`. No s'introdueixen vectors HIGH/CRITICAL nous; les desviacions documentades (Manager bypass, `is_allowed_to_see`) són més restrictives o acceptades al spec §9/G-6. `./init.sh` verd; 22 tests converses verds.

## Hallazgos

| ID | Severidad | OWASP/CWE | Hallazgo | Archivo:línea | Recomendación |
|----|-----------|-----------|----------|---------------|---------------|
| G-C1 | MEDIUM | A03 | Validació literal de `participants[]` al POST crear conversa: elements no-string (p. ex. `{"$gt":""}`) passen a `users.find_one({"username": username})` com a operador Mongo | `conversation_writes.py:289-291` | Rebutjar amb 400 si algun participant no és `str` no buit (G-S1 spec); lookup només per igualtat escalar |
| G-C2 | MEDIUM | A01 | `is_allowed_to_see` no implementat: qualsevol usuari existent pot ser afegit o inclòs en create/join sense comprovació de visibilitat legacy | `conversation_writes.py:289-292`, `add_participant_to_conversation:522` | Desviació documentada impl §Desviacions; tancar com a `debt` o paritat PRE si cal |
| G-C3 | LOW | A01 | Tests unitaris absents per ACL crítics portats al spec §7: kick owner 1:1 (403), owner leave grup (403), non-owner kick, non-owner delete | `tests/test_conversations_rest.py` | Afegir 4 tests mínims abans smoke PRE (lògica `can_remove_participant`/`require_owner` sembla correcta) |
| G-C4 | INFO | A01 | Paràmetres `is_manager` a `conversation_permissions.py` mai passats des del router — MVP més restrictiu que legacy (Manager defer G-6) | `conversation_permissions.py:25-99`, `routers/conversations.py` | Acceptable MVP; documentat |
| G-C5 | INFO | A09 | Sense logging d'esdeveniments kick/delete/transfer (sense PII) | — | Opcional feature `debt` |

## Cobertura vs guard_spec

| Garantía del spec | Estado en código |
|-------------------|------------------|
| Leave (self): `unsubscribe` + OAuth == path user | ✅ `can_remove_participant` L101-107; router passa `oauth_username=actor.username`, `target_username=username` (`routers/conversations.py:227-233`) |
| Kick: permís `kick` sobre subscripció **OAuth** (no target) | ✅ `subscription = get_subscription(oauth_user, conv_id)` + `has_permission(..., "kick")` (`conversation_writes.py:594-599`, `conversation_permissions.py:109-113`) |
| Kick 1:1 owner → 403 | ✅ Requereix tag `group` per kick (`conversation_permissions.py:111-112`); owner 2p no rep `kick` al create (`conversation_writes.py:348-352`) |
| Owner grup no pot marxar | ✅ `is_owner` + `"group" in tags` → deny leave (`conversation_permissions.py:103-104`) |
| Delete conversa només `_owner` | ✅ `require_owner` → `is_owner` (`conversation_writes.py:458-459`, `conversation_permissions.py:131-133`) |
| IDOR `GET /people/{u}/conversations/{id}` | ✅ `can_view_subscription(oauth, path)` abans de query (`routers/conversations.py:189-190`) |
| IDOR kick/leave via path | ✅ Target del path no substitueix OAuth; ACL sobre subscripció invocador |
| PUT MVP whitelist `displayName` | ✅ Només extreu `displayName`; altres camps ignorats (`routers/conversations.py:87-98`) |
| Scope OAuth `widgetcli` | ✅ `auth.py:36-37` |
| Validació ObjectId `conv_id` | ✅ `_conversation_id_filter` (`conversation_writes.py:41-44`) |
| Manager bypass | ⏸ Defer documentat — no wired (més restrictiu) |
| `is_allowed_to_see` | ⏸ Defer documentat — G-C2 |

## Análisis focalizado (kick/leave · delete · IDOR participants path)

### Kick / leave (`DELETE /people/{username}/conversations/{id}`)

```89:113:max-platform/packages/max-api/src/max_api/conversation_permissions.py
def can_remove_participant(
    subscription: dict[str, Any] | None,
    oauth_username: str,
    target_username: str,
    conversation: dict[str, Any],
    *,
    is_manager: bool = False,
) -> tuple[bool, str]:
    ...
    is_self = oauth_username == target_username
    if is_self:
        if is_owner(conversation, oauth_username) and "group" in (conversation.get("tags") or []):
            return False, "leave"
        if not has_permission(subscription, "unsubscribe"):
            return False, "leave"
        return True, "leave"

    if not has_permission(subscription, "kick"):
        return False, "kick"
    if "group" not in (conversation.get("tags") or []):
        return False, "kick"
    return True, "kick"
```

Paritat amb legacy `conversation.py:81-88`: permisos sobre subscripció de `request.creator` (OAuth), `is_self_operation` per leave vs kick. El write layer usa la subscripció de l'OAuth user, no la del target (`conversation_writes.py:594-605`).

### Owner-only delete

```450:459:max-platform/packages/max-api/src/max_api/conversation_writes.py
def delete_conversation(
    ...
) -> None:
    conversation = get_conversation_or_404(conversations, conv_id)
    require_owner(conversation, owner_username)
```

Comprova `_owner == username`, no només pertinença a `participants` — alineat amb RF-7 i `test_conversation_owner_deletes_conversation` legacy.

### IDOR participants path

| Endpoint | Control |
|----------|---------|
| `GET .../people/{u}/conversations/{id}` | 403 si `actor.username != u` (`can_view_subscription`) |
| `POST .../people/{u}/conversations/{id}` | Inviter = OAuth; target = path; `can_add_participant` sobre subscripció inviter |
| `DELETE .../people/{u}/conversations/{id}` | OAuth vs path distingits; no es pot forçar leave alien sense `kick` |

No s'observa confusió path/OAuth que permeti expulsar o marxar per conte d'un altre usuari sense permís.

## Dependencias (si se ejecutó audit)

- `pip-audit`: no disponible al entorn d'auditoria. Sense deps noves crítiques identificades al diff (mongomock dev only).

## Verificación

| Comanda | Resultat |
|---------|----------|
| `./init.sh` (maxserver) | ✅ exit 0 |
| `pytest tests/test_conversations_rest.py tests/test_conversation_subscriptions.py` | ✅ 22 passed |

## Cambios requeridos (si aplica)

Cap bloquejant per al reviewer. Recomanacions no bloquejants:

1. **G-C1:** Validar tipus string de cada element a `request_participants` abans de `_get_user_or_404`.
2. **G-C3:** Tests ACL kick/leave/delete per tancar gap vs spec §7 (~48 casos MVP).
3. **G-C2:** Decidir paritat `is_allowed_to_see` en feature `debt` separada si PRE ho exigeix.
