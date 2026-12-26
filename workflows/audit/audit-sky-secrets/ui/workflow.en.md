---
short_description: Finds secret-shaped env-var references in .sky files that are not declared in secrets[].
long_description: "Scans every .sky in a directory, and every <name>/workflow.sky below it, for credential-looking environment variables that bash, http, loop and mcp_servers values or a bash_file script in the workflow folder read, and that its secrets array does not list. Pure bash, no LLM tokens. A heuristic: a clean result covers only what the output says it checked."
---
A single `scan` node checks each file: a name is secret-shaped if it contains an underscore (e.g. `DATABASE_URL`) or matches `token|secret|password|passwd|apikey|credential` (case-insensitive); `$SKY_*` template vars are exempt. A `${env:NAME}` reference counts as a read. A name counts as declared only on a `secrets = [...]` line in the meta block. Exits non-zero if any undeclared reference is found, if a file or folder cannot be read, or if there is no `.sky` file to scan.

Not seen: `printenv NAME` and other reads without `$`; names with neither an underscore nor a keyword, such as `GHPAT`; whatever a script calls in turn. `script` nodes, scripts outside the workflow folder and other `.sky` files below `dir` are counted on a `NOT checked` line. In a `bash_file` script, a name the script gives a value before it reads it is taken as its own variable; `declare`, `readonly` and `export` without a value do not count. Those of these names that look like credentials are printed for you to check. A line that starts with `#` is skipped as a comment, also inside a heredoc. A `bash_file` line that cannot be read is counted as not checked, and so are `.sky` files in symlinked folders (except a `workflow.sky` directly in one, which is scanned). In inline `bash`, a shell local with an underscore is still reported.

| Variable | Meaning |
|----------|---------|
| `dir` | Directory of `.sky` files to scan (e.g. `.sky/workflows`) |
