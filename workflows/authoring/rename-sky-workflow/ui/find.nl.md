---
short_description: Lost het bronbestand op en toont elke referentie die de rename gaat raken.
long_description: Zoekt de workflow op, weigert wanneer een naam iets anders bevat dan ASCII-letters, cijfers, - en _, wanneer de nieuwe naam niet met een letter begint, wanneer de doelnaam al bestaat of wanneer apply niet zou kunnen afronden (bestand is een symlink of alleen-lezen, geen exacte name-regel), en print elke skyway run-referentie naar de oude naam die de apply-stap gaat herschrijven. De gate toont dit overzicht zodat de mens een exacte, bekende wijziging goedkeurt.
---

Puur bash. Stopt de run wanneer de bron ontbreekt (met mapinhoud), de doelnaam bezet is of een bestand niet herschreven kan worden.
