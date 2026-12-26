---
short_description: Executes the rename - git mv, meta name fix, reference rewrite.
long_description: "Moves the file with git mv, updates its meta name and replaces every 'skyway run <old>' in the .sky files of the directory. A longer name that starts with the old one is left alone. Before the first write it refuses a read-only directory, an unreadable .sky file, a symlinked or read-only workflow or caller, an existing target (also a dangling symlink) and a meta block without the exact line name = 'old-name'. A failure while writing, such as a full disk, can still leave a partial rename: check git status if this step fails."
---

Pure bash. The reference rewrite is a plain text replace of `skyway run <old>` -> `skyway run <new>`. No other form of reference is rewritten.
