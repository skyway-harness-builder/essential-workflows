---
short_description: Lint elke kandidaat en deelt hem in als PASS, FAIL of SKIP.
long_description: Draait `skyway lint` op elk kandidaatbestand. Lint-schone bestanden die nog niet in het doel bestaan komen met een checksum in een tijdelijk bestand dat alleen bij deze run hoort; fouten worden gelogd met hun SKY-* foutcodes; bestanden met dezelfde naam die al in het doel staan krijgen SKIP.
---
Levert de PASS/FAIL/SKIP-sets die de handmatige poort zal tonen. Alleen deze PASS-bestanden kunnen geïmporteerd worden, en alleen met de inhoud die ze nu hebben. De eerste uitvoerregel noemt de lijst in `$TMPDIR` (anders `/tmp`). Een afgewezen of mislukte run kan die daar achterlaten; alleen jij kunt hem lezen en er staan namen en checksums in.
