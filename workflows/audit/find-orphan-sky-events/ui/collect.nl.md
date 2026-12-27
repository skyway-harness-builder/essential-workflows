---
short_description: Leest listener- en emitter-eventnamen uit elk .sky-bestand naar werklijsten.
long_description: Haalt trigger.sky_event.event-namen en elke emit-naam uit bestanden onder $SKY_DIR, voor alle drie de emit-vormen (`emit = "x"`, `emit.name = "x"`, JSON-object). Schrijft twee werklijsten in een tijdelijke map van deze run voor de match-stap.
---
Commentaarblokken, promptblokken en `#`-regels tellen niet mee. De map (`sky-orphan.*` in `$TMPDIR`, anders `/tmp`) kun alleen jij lezen; een run die vóór `report` stopt kan haar achterlaten, veilig te verwijderen.
