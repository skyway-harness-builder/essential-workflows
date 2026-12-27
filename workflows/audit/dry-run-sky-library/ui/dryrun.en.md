---
short_description: Dry-runs each discovered workflow and classifies it PASS, FAIL, or SKIP.
long_description: Runs `skyway run --dry-run` per workflow, by name from the repo that holds it, and captures the first diagnostic line on failure. SKIP is a heuristic for workflows that need vars the audit cannot supply.
---
Runs after `discover`. A file that does not load, or whose `name` field differs from its filename, is FAIL.
