---
short_description: Hernoemt een .sky-workflow - git mv, meta-naam fixen en referenties herschrijven - achter een handmatige gate.
long_description: Een workflow hernoemen raakt drie dingen tegelijk - de bestandsnaam, het meta-naamveld en elke skyway run-referentie in de library - en één missen breekt aanroepers. Deze workflow doet alle drie achter een handmatige goedkeuringsgate en lint daarna het resultaat. Alleen de letterlijke skyway run-vorm wordt herschreven; voor de andere vormen die hij herkent waarschuwt hij. Puur bash, geen LLM-tokens.
---

Draait in vier stappen: **find** (lost het bestand op, weigert een onveilige naam, een bestaand doel of een bestand dat niet herschreven kan worden, toont `skyway run <old>`-hits), **confirm** (handmatige gate, timeout 1u), **apply** (`git mv` + `name =` fixen + referenties tekstueel vervangen), **verify** (faalt als het oude bestand er nog is, `skyway lint` op het hernoemde bestand, waarschuwt bij restjes).

Invoer via `--var`:

| Variabele | Betekenis |
|-----------|-----------|
| `dir` | Map waarin de workflow staat (bijv. `.sky/workflows`) |
| `name` | Huidige kebab-case bestandsnaam (zonder `.sky`) |
| `new-name` | Nieuwe kebab-case bestandsnaam + workflow-naam (zonder `.sky`) |
