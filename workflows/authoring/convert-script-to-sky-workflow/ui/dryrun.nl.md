---
short_description: Best-effort dry-run van de nieuwe workflow.
long_description: Draait skyway run op de gegenereerde workflow met de dry-run-vlag en slikt elke fout in, zodat een falende dry-run de run niet laat falen. Puur informatieve slotstap.
---

Puur bash: `skyway run <name> --dry-run || true`. Draait alleen wanneer **lint** slaagde.
