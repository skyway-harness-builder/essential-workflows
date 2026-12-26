---
short_description: Vindt secret-achtige env-var-referenties in .sky-bestanden die niet in secrets[] gedeclareerd zijn.
long_description: "Scant elk .sky-bestand in een map, en elke <naam>/workflow.sky eronder, op credential-achtige omgevingsvariabelen die bash-, http-, loop- en mcp_servers-waarden of een bash_file-script in de workflowmap lezen en die niet in de secrets-array staan. Puur bash, geen LLM-tokens. Een heuristiek: een schoon resultaat dekt alleen wat de uitvoer als gecontroleerd noemt."
---
Eén `scan`-node controleert elk bestand: een naam is secret-achtig als hij een underscore bevat (bijv. `DATABASE_URL`) of matcht op `token|secret|password|passwd|apikey|credential` (hoofdletterongevoelig); `$SKY_*`-templatevariabelen zijn uitgezonderd. Een `${env:NAME}`-verwijzing telt als lezen. Een naam telt alleen als gedeclareerd op een `secrets = [...]`-regel in het meta-blok. Stopt met een foutcode als er een ongedeclareerde referentie is, als een bestand of map niet leesbaar is, of als er geen `.sky`-bestand is om te scannen.

Niet gezien: `printenv NAME` en andere reads zonder `$`; namen zonder underscore of sleutelwoord, zoals `GHPAT`; alles wat een script op zijn beurt aanroept. `script`-nodes, scripts buiten de workflowmap en andere `.sky`-bestanden onder `dir` worden geteld op een `NOT checked`-regel. In een `bash_file`-script geldt een naam die het script toekent voordat het hem leest als eigen variabele. In inline `bash` wordt een shell-local met een underscore nog steeds gemeld.

| Variable | Meaning |
|----------|---------|
| `dir` | Map met `.sky`-bestanden om te scannen (bijv. `.sky/workflows`) |
