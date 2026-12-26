---
short_description: Scans each workflow for undeclared secret-shaped env-var references.
long_description: "Takes environment-variable names from bash, http, loop and mcp_servers values and from bash_file scripts in the workflow folder, keeps the credential-looking ones, subtracts the secrets[] of the meta block and reports the rest. Prints what it checked and what it did not. Exits non-zero on an undeclared reference, an unreadable file or folder, or no .sky file."
---
Ordinary shell locals are ignored to keep noise down; silence a real finding by declaring it in `secrets = [...]`. `SKY_*` and `BASH_*` names are exempt. Names a `bash_file` script was assumed to own are printed when they look like credentials. Not seen: `printenv NAME`, names such as `GHPAT`, and what the `NOT checked` line counts.
