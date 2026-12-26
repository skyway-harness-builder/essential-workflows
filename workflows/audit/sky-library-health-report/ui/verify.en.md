---
short_description: Asserts HEALTH.md was written and is non-empty.
long_description: "Final sanity check after the render step: confirms the HEALTH.md file exists in the library directory and contains content. Fails the run if this run did not produce the report."
---
Checks `$SKY_DIR/HEALTH.md` is a regular file with a non-zero size.
