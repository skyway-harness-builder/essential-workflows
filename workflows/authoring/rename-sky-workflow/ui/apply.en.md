---
short_description: Executes the rename - git mv, meta name fix, reference rewrite.
long_description: Moves the file with git mv, updates its meta name field to the new name, and text-replaces every skyway run reference to the old name in the .sky files of the directory using sed. A longer name that starts with the old one is left alone. All three edits happen in one step so the library never sees a half-renamed state.
---

Pure bash. The reference rewrite is a plain text replace of `skyway run <old>` -> `skyway run <new>`.
