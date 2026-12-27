---
short_description: Reads listener and emitter event names from every .sky file into scratch lists.
long_description: Extracts trigger.sky_event.event names and every emit name from files under $SKY_DIR, covering these emit forms (`emit = "x"`, `emit.name = "x"`, JSON object). Writes two scratch lists into a temp folder of this run for the match step.
---
A plain value is read with or without quotes, and the trigger also as `trigger.sky_event = {"event":"x"}` or `trigger = {"sky_event":{"event":"x"}}`. Comment blocks, prompt blocks and `#` lines do not count. Not read: other key capitalisation (`Emit`), `\u` escapes, a key given twice, `steps = [...]` in the meta block. The folder (`sky-orphan.*` in `$TMPDIR`, else `/tmp`) is readable by you only; a run that stops before `report` can leave it behind, safe to delete.
