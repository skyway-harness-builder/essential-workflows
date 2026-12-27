---
short_description: Best-effort dry-run van de nieuwe workflow.
long_description: Draait skyway run op de gegenereerde workflow met de dry-run-vlag en slikt elke fout in, zodat een half-geldig concept toch output laat zien in plaats van de hele run te laten falen. Puur informatieve slotstap.
---

Puur bash: `skyway run <name> --dry-run || true`. Draait alleen wanneer **lint** slaagde.
