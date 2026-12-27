---
short_description: Re-lints every imported file and cleans up the staging list.
long_description: Runs `skyway lint` on each newly-copied file to confirm it is still clean in its new home, then removes the run's staging list. Exits nonzero if any imported file is broken, failing the run.
---
Final safety check: an import only counts as successful when every landed file lints clean in the target directory. This step runs only after a successful finalize; after a failed or rejected run the staging list (`sky-import-stage.*` in `$TMPDIR`, else `/tmp`) can stay behind. It is readable by you only and safe to delete. A `finalize` that is killed outright can also leave `sky-import-copy.*` there (mode 700, one source file), safe to delete.
