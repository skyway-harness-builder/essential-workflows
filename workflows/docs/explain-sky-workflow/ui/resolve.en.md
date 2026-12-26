---
short_description: Verifies the target file exists.
long_description: Asserts the workflow file exists, exiting with a clear message when it does not so the explain step never runs on a missing file. Prints the resolved path. Read-only - no mutation.
---

Pure bash. Checks `"$SKY_DIR/$SKY_NAME.sky"`; output reaches the explain prompt as `$resolve.output`.
