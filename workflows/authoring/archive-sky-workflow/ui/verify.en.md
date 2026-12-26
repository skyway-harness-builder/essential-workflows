---
short_description: Lints the moved file at its new location.
long_description: Checks that the workflow is at its post-move path, then runs skyway lint on it. Exits non-zero when the file is not there or fails lint, so a broken archive or restore surfaces immediately.
---

Runs `skyway lint` on the moved file. Cheap final check — moving a file should never change its content.
