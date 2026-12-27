---
short_description: Copies the approved files into the target directory.
long_description: After the gate is approved, copies each approved PASS file into the target directory, never overwriting an existing file and never taking content that changed after validate. Prints a kept/skipped manifest so you can see exactly what landed.
---
To replace an existing workflow, remove or rename the target file first and re-run — this step will not overwrite.

A file is also skipped when its source changed, went away or became a symlink while the gate was open. Files added to the source after validate are not imported. Run again to review them.

An imported file gets the default mode, so an exec bit or mode 600 of the source is not copied.
