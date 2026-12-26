---
short_description: Legt de logs van de gefaalde run en de workflow-broncode vast.
long_description: Bevestigt dat het .sky-bestand bestaat, roept `skyway logs <run>` best-effort aan (logs kunnen deels of niet beschikbaar zijn), en print logs plus broncode voor de diagnose-stap. Eindigt niet-nul als de run-id ontbreekt.
---
Alles wat het vastlegt komt als `$fetch.output` in de diagnoseprompt, met een spatie na elke `@`.
