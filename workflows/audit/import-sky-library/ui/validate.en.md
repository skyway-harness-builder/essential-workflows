---
short_description: Lints each candidate and sorts it into PASS, FAIL, or SKIP.
long_description: Runs `skyway lint` on every candidate file. Lint-clean files that do not yet exist in the target are listed, with a checksum, in a temp file that belongs to this run; failures are logged with their SKY-* error codes; same-named files already in the target are marked SKIP.
---
Produces the PASS/FAIL/SKIP sets the manual gate will display. Only these PASS files can be imported, and only with the content they have now. The first output line names the list in `$TMPDIR` (else `/tmp`). A refused or failed run can leave it there; it is readable by you only and holds names and checksums.
