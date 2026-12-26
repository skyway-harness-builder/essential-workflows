---
short_description: Voert de rename uit - git mv, meta-naam-fix, referentie-herschrijving.
long_description: "Verplaatst het bestand met git mv, werkt de meta-naam bij en vervangt elke 'skyway run <old>' in de .sky-bestanden van de map. Een langere naam die met de oude begint blijft ongemoeid. Voor de eerste schrijfactie weigert hij een alleen-lezen map, een onleesbaar .sky-bestand, een workflow of aanroeper die een symlink of alleen-lezen is, een bestaand doel (ook een dode symlink) en een meta-blok zonder de exacte regel name = 'oude-naam'. Een fout tijdens het schrijven, zoals een volle schijf, kan nog steeds een halve rename achterlaten: controleer git status als deze stap faalt."
---

Puur bash. De referentie-herschrijving is een platte tekstvervanging van `skyway run <old>` -> `skyway run <new>`. Andere verwijzingsvormen worden niet herschreven.
