---
short_description: Controleert dat het doelbestand bestaat.
long_description: Controleert dat het workflowbestand bestaat en eindigt met een duidelijke melding wanneer dat niet zo is, zodat de explain-stap nooit op een ontbrekend bestand draait. Print het gevonden pad. Alleen-lezen - geen mutatie.
---

Puur bash. Controleert `"$SKY_DIR/$SKY_NAME.sky"`; de output komt als `$resolve.output` in de explain-prompt.
