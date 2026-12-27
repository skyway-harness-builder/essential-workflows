---
short_description: Kopieert de goedgekeurde bestanden naar de doelmap.
long_description: Kopieert na goedkeuring van de poort elk goedgekeurd PASS-bestand naar de doelmap, zonder ooit een bestaand bestand te overschrijven en zonder inhoud over te nemen die na validate is gewijzigd. Print een kept/skipped-manifest zodat je precies ziet wat is geland.
---
Om een bestaande workflow te vervangen: verwijder of hernoem eerst het doelbestand en draai opnieuw — deze stap overschrijft niet.

Een bestand wordt ook overgeslagen als de bron is gewijzigd, verdwenen of een symlink is geworden terwijl de poort openstond. Bestanden die na validate aan de bron zijn toegevoegd worden niet geïmporteerd. Draai opnieuw om ze te beoordelen.

Een geïmporteerd bestand krijgt de standaardrechten, dus een exec-bit of mode 600 van de bron wordt niet overgenomen.
