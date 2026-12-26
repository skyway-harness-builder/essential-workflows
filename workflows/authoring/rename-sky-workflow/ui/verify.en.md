---
short_description: Lints the renamed file and warns on leftover old-name references.
long_description: "Fails when the old file is still there, when skyway lint fails or when the meta name does not match the new filename. Warns about files that may still name the old workflow: skyway run with options or a quoted name, invoke targets, and references in subdirectories."
---

Pure bash. Leftover references are flagged for manual review, not auto-fixed. Other ways of naming a workflow are not detected.
