# Implementació — deuda BL-1: 14 tests fallidos

**Data:** 2026-06-26 · **Tipus:** debt · **Package:** max

## Problema

Suite `./bin/test`: 727 tests, **13 failures + 1 error** (baseline BL-1).

## Causas raíz

| Grupo | Causa | Fix |
|-------|-------|-----|
| 5× test_files + 3× messages_acls | `RGBA` PNG → JPEG thumb sin convertir | `activity.py`: `convert('RGB')` antes de `.save(..., "JPEG")` |
| 3× test_avatars twitter | `mock_get` llamaba `requests_get` real → HTTPretty+gevent SSL crash | `mock_get`: servir avatar local para URLs twimg |
| 1× test_twitter_api | `requests.get` sin try/except ante HTTPretty/gevent | `twitter.py`: try/except en download |
| 1× test_conversations | Límite hardcoded 50 vs `CONVERSATION_PARTICIPANTS_LIMIT=200` | Test usa constante del código |
| 3× test_formatters bitly | `mock_requests_obj` sin `.content`; bitly sin mock en integración | `mock_get` bitly + patch get en formatters |

## Archivos tocados

- `src/max/max/models/activity.py`
- `src/max/max/utils/twitter.py`
- `src/max/max/tests/base.py`
- `src/max/max/tests/test_conversations.py`
- `src/max/max/tests/test_formatters.py`

## Verificación

```bash
./scripts/start-test-mongo.sh
./bin/test   # 727 tests, 0 failures, 0 errors, 20 skipped
./init.sh    # verde
```
