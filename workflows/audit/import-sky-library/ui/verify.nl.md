---
short_description: Lint elk geïmporteerd bestand opnieuw en ruimt de staging-lijst op.
long_description: Draait `skyway lint` op elk vers gekopieerd bestand om te bevestigen dat het op zijn nieuwe plek nog schoon is, en verwijdert daarna de staging-lijst van de run. Eindigt met een niet-nul exitcode als een geïmporteerd bestand kapot is, waardoor de run faalt.
---
Laatste veiligheidscheck: een import telt pas als geslaagd wanneer elk geland bestand schoon lint in de doelmap. Deze stap draait alleen na een geslaagde finalize; na een mislukte of afgewezen run kan de staging-lijst (`sky-import-stage.*` in `$TMPDIR`, anders `/tmp`) achterblijven. Alleen jij kunt hem lezen en je mag hem verwijderen. Een `finalize` die hard wordt afgebroken kan daar ook `sky-import-copy.*` achterlaten (mode 700, één bronbestand), veilig te verwijderen.
