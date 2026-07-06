# Fix — &lt;NNN&gt;-&lt;name&gt;: &lt;títol del bug&gt;

> **Plantilla brownfield per a `type: fix`.** Spec **mínim** d'un bug en
> producció. L'`architect` (o el `leader` per a fixes petits) la copia a
> `specs/<NNN>-<name>/spec.md`. Flux: reproduir → test de caracterització (RED)
> → fix (GREEN) → guard (diff) → reviewer. Veure [`recursos/HARNESS-BROWNFIELD.md`](../../recursos/HARNESS-BROWNFIELD.md) §8.2.

- **Feature id:** &lt;n&gt; · **type:** `fix`
- **Bug / ticket:** `#<n>`
- **Package:** `<package>`
- **Modelo de dominio:** [`../DOMAIN.md`](../DOMAIN.md)

## 1. Símptoma (què falla en producció)

&lt;Comportament observat, com es reprodueix, abast (% usuaris, condicions). 2-3 frases.&gt;

## 2. Comportament correcte esperat

&lt;Què hauria de passar. Si depèn d'una regla de domini, cita la `RN-n` i indica
si està **validada** amb negoci o encara és hipòtesi.&gt;

## 3. Causa arrel (si es coneix)

&lt;Fitxer:línia. Si el mòdul estava en quarantena, indica-ho: surt de quarantena
amb aquest fix.&gt;

## 4. Test de caracterització (xarxa de seguretat)

- **Test que reprodueix el bug (RED):** &lt;ruta del test + què comprova&gt;
- Si el mòdul no tenia tests: aquest test captura el comportament **actual** abans
  de canviar res.

## 5. Criterios de aceptación

> Es copien al `acceptance` de la feature a `feature_list.json`.

- [ ] El test de caracterització passa de **RED a GREEN** amb el fix.
- [ ] &lt;criteri observable del comportament correcte&gt;
- [ ] `./init.sh` verd (la cobertura **no baixa** del baseline; el ratchet es manté).
- [ ] `guard` revisa el **diff**: cap regressió de seguretat.

## 6. Abast del canvi (acotat)

**Entra:** &lt;el fix mínim + el seu test&gt;
**NO entra:** &lt;refactor del mòdul "ja que hi som" — això seria `type: debt` a part&gt;
