---
short_description: Resolves the source file and previews every reference the rename will touch.
long_description: Locates the workflow, refuses when a name holds anything but ASCII letters, digits, - and _, when the new name does not start with a letter, when the target name already exists or when apply could not finish (symlinked or read-only file, no exact name line), and prints every skyway run reference to the old name that the apply step will rewrite. The gate shows this preview so the human approves an exact, known change.
---

Pure bash. Stops the run when the source is missing (listing the directory), the destination name is taken or a file cannot be rewritten.
