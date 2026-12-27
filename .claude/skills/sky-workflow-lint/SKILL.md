---
name: sky-workflow-lint
description: Lint code table and self-check for fixing SKY-WF-* errors in .sky workflows. Use when reading skyway lint output and applying fixes.
category: skylence
tags: [skylence, sky, workflow, lint, errors]
---

<!-- Generated from .claude/skills/sky-workflow-authoring/SKILL.md. Do not edit; run: bash scripts/gen-skills.sh -->

# SKY-WF-* Lint Codes

## Lint Codes (SKY-WF-*)

| Code | Meaning |
|------|---------|
| 001–007 | parse / validation / name-not-found / read / cycle / no-steps / section-format |
| 010–012 | command file: not found / parse error / no prompt body |
| 020–024 | DAG: dup id / unknown depends_on / no exec kind / self-dependency / >1 exec kind |
| 030–033 | bad `$node.output` ref / `when` parse / invalid `trigger_rule` / invalid `output_style` |
| 034–036 | http url required / eval source required / eval needs exactly one assertion |
| 037–038 | loop body can't be http·eval·wait / loop.until needs exactly one bash·eval |
| 039–040 | wait.channel invalid / wait.timeout invalid duration |
| 041–043 | chain_from: not prompt/command node / not in depends_on / target not prompt/command |
| 044–046 | exceeds max node count / JSON Schema validation / loop.max over cap |
| 047–048 | bare `{{var}}` in http.body JSON / bash sink receives prompt-node output |
| 049–051 | mcp_servers bad shape / name collision / claude.isolation invalid |
| 052–054 | script.runtime bad or templated deps / runtime binary missing / sandbox path escapes repo |
| 055–057 | `${env:NAME}` undeclared / empty name / unsupported location |
| 058–060 | loop.idle_timeout_ms misuse / permissions:interactive needs loose / output_format not valid JSON Schema |
| 061–063 | bare `ultrathink`/`ultraplan`/`ultrareview` keyword / learnings config invalid / destructive bash without safety |
| 064–069 | invoke: dynamic target / inside loop / self-invoke / not found · acquire_lock: key required / bad ttl |
| 078–084 | spawn: workers empty / empty id / empty prompt / bad max_wait / bad on_idle / contradictory boundary / `**` glob |
| 085–089 | council: members empty / empty member / synthesis empty / bad max_wait / negative budget |
| 091–095 | review path empty / links entry bad / check_run conclusion invalid / check_run without event / sentry·linear no events |
| 096–098 | schedule: cron field required / cron expression invalid (5-field) / timezone not a valid IANA location |
| 099–101 | bash_file mutually exclusive with bash / file not found / shellcheck warning (non-blocking) |
| 102 | `※<id>※` doc block names a nonexistent node id (warning, non-blocking) |
| 103 | an extensionless `ui` path resolves to no markdown files (warning), at workflow level in `⊕meta⊕` or on a node: create the missing file(s) or remove the key. A `.md` path is not checked |
| 104–107 | foreach: `items` missing/empty/not strings (or literal array over 100) / body not exactly one of prompt·command·bash·bash_file·script (or combined with `loop` or another incompatible modifier) / `max_concurrency` out of 0–32 / `chain_from` set on or targeting a foreach node |
| 108–110 | params: `{{var}}` neither declared in `params` nor trigger/system data (warning) / `invoke.vars` misses a required target param or names an undeclared one / `invoke.vars` value does not match the param's type or enum (a `{{var}}` or `$<id>.output` reference fails for number, boolean and enum). 067, 109 and 110 are reported by `skyway lint --scope all`, not when linting one file |
| 111–112 | bash, warnings: `curl` without `--fail`/`-f` / `curl` without `--max-time`/`-m` |
| 113 | `retry` on a sink-like node of any kind (send, post, create, …) (warning) |
| 114 | bash body is essentially one `curl` call (info): use an `http` node |
| 115 | `thinking.mode` is `"enabled"` or `"disabled"` (warning): use `"adaptive"` and set depth with `effort` |
| 116 | invalid `params` declaration: bad name, missing or unknown `type`, bad `enum`, or `default` not matching the type |
| 117 | node `hooks` or `hooks.pre_tool_use.inject` without `claude.isolation = "loose"`: strict's `--bare` skips them, so a strict run refuses to start |
| 118 | a `ui` file's frontmatter is not valid YAML or has a wrong-typed field (error): skyway ignores it, so the dashboard shows no short or long description |

## Common Fixes

| Symptom | Fix |
|---------|-----|
| SKY-WF-030 | Fix the node id in the `when`'s `$id.output` reference (usually a typo), or add the missing node |
| SKY-WF-031 | Quote the RHS of `when`: `when = "$x.output == 'value'"` |
| SKY-WF-042 | Add `chain_from` target to `depends_on` |
| SKY-WF-055 | Add every `${env:NAME}` reference to the `secrets` array |
| SKY-WF-063 | Add `safety = "requires_permission"` to destructive bash nodes |
| SKY-WF-103 | Create the missing markdown file at the declared path, or remove the `ui` key |
| SKY-WF-104 | Set `foreach.items` to a non-empty string array or a `$node.output`/`{{var}}` string reference |
| SKY-WF-105 | Give the foreach node exactly one prompt/command/bash/script body; drop any `loop` block |
| SKY-WF-107 | Remove `chain_from` — foreach items run in separate sessions; read the node's aggregate output downstream instead |
| SKY-WF-117 | Add `claude.isolation = "loose"` to `⊕meta⊕`. Deny lists (`denied_tools`, `pre_tool_use.deny`) work under strict and don't need it |
| SKY-WF-118 | Quote the value the error points at; the usual cause is an unquoted colon followed by a space inside it (`long_description: "Checks the data: …"`) |

## Self-Check Before Finishing

1. Exactly one trigger (or none = manual); `name` matches the filename.
2. Every `∆id∆` has a matching `§id§`; exactly one execution kind per node.
3. Every `chain_from` is in `depends_on` and targets a prompt/command node; every `when` RHS is quoted.
4. No `{{var}}` in bash/script/loop bodies; all `$SKY_*` shell-quoted; every `${env:NAME}` declared in `secrets`.
5. If `ui` is set in `⊕meta⊕` or on any node, the referenced markdown file(s) exist relative to the `.sky` file. SKY-WF-103 warns only for the extensionless form, so check a `.md` path yourself. Their frontmatter must be valid YAML: quote any value that contains a colon followed by a space (`long_description: "Checks the data: …"`), or skyway ignores the frontmatter and lint fails with SKY-WF-118. Workflow-level `ui` in `⊕meta⊕` additionally supports a `changelog` list (`version`, `date`, `note`) in its frontmatter.
6. Every node with `depends_on` sets `trigger_rule`; a gate, every node below it and every node with an outside or destructive effect use `all_success` (`one_failure` for a repair step, `one_success` only where branches that exclude each other meet).
7. `skyway lint` passes clean.
