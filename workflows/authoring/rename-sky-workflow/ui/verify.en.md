---
short_description: Lints the renamed file and warns on leftover old-name references.
long_description: Runs skyway lint on the renamed workflow, fails when its meta name does not match the new filename, and scans for skyway run references to the old name outside the rewritten files, for example in a subdirectory.
---

Pure bash. Leftover references are flagged for manual review, not auto-fixed.
