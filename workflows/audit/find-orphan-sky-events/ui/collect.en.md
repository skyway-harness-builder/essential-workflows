---
short_description: Reads listener and emitter event names from every .sky file into scratch lists.
long_description: Extracts trigger.sky_event.event names and every emit name from files under $SKY_DIR, covering all three emit forms (`emit = "x"`, `emit.name = "x"`, JSON object). Writes two scratch lists into a temp folder of this run for the match step.
---
Comment blocks, prompt blocks and `#` lines do not count. The folder (`sky-orphan.*` in `$TMPDIR`, else `/tmp`) is readable by you only; a run that stops before `report` can leave it behind, safe to delete.
