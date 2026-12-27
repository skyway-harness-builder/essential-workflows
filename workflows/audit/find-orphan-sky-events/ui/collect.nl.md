---
short_description: Leest listener- en emitter-eventnamen uit elk .sky-bestand naar werklijsten.
long_description: Haalt trigger.sky_event.event-namen en elke emit-naam uit bestanden onder $SKY_DIR, voor deze emit-vormen (`emit = "x"`, `emit.name = "x"`, JSON-object). Schrijft twee werklijsten in een tijdelijke map van deze run voor de match-stap.
---
Een enkele waarde wordt met of zonder aanhalingstekens gelezen, en de trigger ook als `trigger.sky_event = {"event":"x"}` of `trigger = {"sky_event":{"event":"x"}}`. Commentaarblokken, promptblokken en `#`-regels tellen niet mee. Niet gelezen worden andere hoofdletters in een sleutel (`Emit`), `\u`-escapes, een dubbel opgegeven sleutel en `steps = [...]` in het meta-blok. De map (`sky-orphan.*` in `$TMPDIR`, anders `/tmp`) kun alleen jij lezen; een run die vóór `report` stopt kan haar achterlaten, veilig te verwijderen.
