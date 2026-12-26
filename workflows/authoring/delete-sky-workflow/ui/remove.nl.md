---
short_description: Verwijdert het workflowbestand na goedkeuring.
long_description: Draait alleen nadat de confirm-gate is goedgekeurd en verwijdert het bestand met rm, na de naam opnieuw te controleren (geen /). De laatste stap van de run - er is geen undo buiten je versiebeheer.
---

Puur bash: `rm {{dir}}/{{name}}.sky`.
