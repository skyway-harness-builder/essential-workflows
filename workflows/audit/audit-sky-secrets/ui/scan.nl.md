---
short_description: Scant elke workflow op ongedeclareerde secret-achtige env-var-referenties.
long_description: "Haalt namen van omgevingsvariabelen uit bash-, http-, loop- en mcp_servers-waarden en uit bash_file-scripts in de workflowmap, houdt de credential-achtige over, trekt de secrets[] van het meta-blok af en rapporteert de rest. Meldt wat wel en niet is gecontroleerd. Stopt met een foutcode bij een ongedeclareerde referentie, een onleesbaar bestand of map, of geen .sky-bestand."
---
Gewone shell-locals worden genegeerd om ruis te beperken; onderdruk een echte bevinding door hem te declareren in `secrets = [...]`. `SKY_*`- en `BASH_*`-namen zijn uitgezonderd. Namen die als eigen variabele van een `bash_file`-script zijn aangenomen worden afgedrukt als ze op credentials lijken. Niet gezien: `printenv NAME`, namen als `GHPAT`, en wat de `NOT checked`-regel telt.
