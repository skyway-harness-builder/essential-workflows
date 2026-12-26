---
short_description: Reads the source file to convert.
long_description: Cats the shell script, Makefile target, or cron line given in source so the run log shows what is converted. Exits with an error when the file is missing or empty, halting the run before any tokens are spent.
---

Pure bash. Fails when the source is missing; the author step then reads the file itself.
