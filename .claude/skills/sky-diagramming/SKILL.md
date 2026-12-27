---
name: sky-diagramming
description: Document a .sky workflow for human readers, covering the delimiter blocks, comment and annotation rules, DAG shape and diagram choice. Use when drawing or updating a workflow diagram or its ※※ comments.
category: skylence
tags: [skylence, sky, workflow, diagram, docs]
---

<!-- Generated from .claude/skills/sky-workflow-authoring/SKILL.md. Do not edit; run: bash scripts/gen-skills.sh -->

# Diagramming a .sky Workflow

## Two Audiences (read this first)

A `.sky` file is written for two readers with **opposite** priorities. Get this right and everything else follows.

- **The workflow body — `∆` prompt blocks, config keys, node ids — is for the AI that runs the node.** Optimize purely for the model executing the task correctly. Be terse, telegraphic, machine-oriented. **Do not care whether a human can read it**, and do not pad or soften it for human eyes — the end user never reads the prompt body, by design. It only has to *work*. (Keep it English; see Language below.)
- **The `※※` comment blocks are for the human.** The exact opposite goal: a person should open the file and immediately understand what it does, why, and how the pieces connect. Optimize hard for human comprehension — clear prose and, when a picture helps, a diagram.

When the two pull in different directions, keep the prompt body machine-optimal and move every human-oriented explanation into a `※※` block.

**Prompt body (wrong, AI defaults to this):**
```
Steps:
1. Read the file at {{path}}.
2. Check each function for error handling gaps.
3. For each gap found, note the function name and what is missing.
4. Output a summary of your findings.
```
**Prompt body (correct):**
```
Read {{path}}. For each function missing error handling, note its name and what's missing. Output a summary.
```
Same instruction, one line, no ceremony. The model executes it identically.

**Per-node `※<id>※` annotations** use the typed opener so the block is associated with a specific node. Body: one terse prose sentence describing the node's purpose, followed by the edges it carries (only edges that exist; never list absent ones). No key/value lists, no "Step N" prefixes.

Wrong (lists absent edges, uses list format):
```
※resolve※
Entry node. No LLM. Normalizes the issue reference.
depends_on: none (DAG root).
trigger_rule: n/a.
chain_from: none.
when: none.
※※
```
Correct:
```
※resolve※
Bash root node. Normalizes the issue reference so all downstream nodes read it the same way regardless of trigger path.
※※
```
Only mention depends_on, trigger_rule, chain_from, when, or loop when they are actually set on the node.

## Delimiter Blocks

```
⊕meta⊕   ⊕⊕     workflow metadata; required, exactly one per file
§<id>§   §§     DAG node config; <id> is the node identifier
∆<id>∆   ∆∆     node prompt body; pairs with §<id>§ by matching id; Claude receives it verbatim
※※       ※※     doc / comment block; content is discarded by the parser
```

Inside `⊕meta⊕` and `§<id>§`, each setting is one line, `key = value`. **An object value is JSON on that one line, with quoted keys:** `retry = {"max_attempts":2}`. TOML inline tables (`=` inside the braces) fail to parse (SKY-WF-001). Dotted keys build the same object one field per line: `retry.max_attempts = 2`.

## DAG Shape & Data Flow

`depends_on` defines edges; nodes with no path between them run in parallel. A diagram explains a non-trivial DAG far better than a node list:

```
          trigger  (manual | github | sky_event)
                       │
                       ▼
                  ┌─────────┐
                  │ classify│  haiku → JSON
                  └─────────┘
                 ╱     │      ╲      depends_on = ["classify"]   ← fan-out, run in parallel
                ▼      ▼       ▼     (each reads $classify.output)
            ┌──────┐┌──────┐┌──────┐
            │  a   ││  b   ││  c   │
            └──────┘└──────┘└──────┘
                 ╲     │      ╱      depends_on = ["a","b","c"]  ← join
                  ▼    ▼     ▼       trigger_rule = "one_success"
                  ┌───────────┐
                  │ synthesize│
                  └───────────┘
                       │  chain_from = "synthesize"  ← resumes the same Claude session
                       ▼
                  ┌─────────┐
                  │   fix   │ ⟲  loop.until.bash = "make test"   ← repeats body until exit 0 (loop.max)
                  └─────────┘
                       │  emit = {"name":"fixed"}  → fires any workflow with trigger.sky_event.event = "fixed"
                       ▼
                     done
```

- **Edge** = `depends_on`. Upstream output reaches prompt/http/eval nodes, `invoke.vars` values and `spawn` worker prompts as `$<id>.output`, and bash/script nodes as `$SKY_OUTPUT_<ID>`.
- **Parallel** = sibling nodes sharing a dependency; `trigger_rule` decides when the join fires (`all_done` default, `one_success`, …).
- **Failure does not stop the flow by itself.** The default `all_done` runs a node after a dependency failed. A gate (`wait`, `approval`) and every node with an outside or destructive effect (writes, deletes, pushes, sends, creates) needs `trigger_rule = "all_success"`. That holds for every node below a gate, not only the first one. A skipped dependency is not a success either, so `all_success` also skips below a node that was skipped on purpose. Where exclusive `when` branches meet again, give each branch `all_success` and the join `one_success`, also below a gate: `all_success` would never run the join. `one_success` is only right when the branches exclude each other, because after parallel dependencies it runs even when one of them failed. Keep `all_done` only where the node must run either way, and say why in its `※` comment. The other exception is a repair step that exists to run after a failure, which uses `one_failure`.
- **Session reuse** = `chain_from` (solid intent, not a new edge — must also be in `depends_on`).
- **Loop** = `⟲`, a modifier on the body kind.
- **Fan-out to workers** inside one node = `spawn` / `council` (not separate DAG nodes).

**Diagram the flow when a picture beats words.** When a workflow branches, fans out, loops, or gates — or any time a diagram conveys it faster than prose — put one in a `※※` comment block. Pick the **most pragmatic form for the case**, not a fixed one:

- **ASCII** (boxes/arrows, like the DAG above) — renders everywhere: terminals, plain diffs, any viewer. Default for structural DAG shape.
- **Mermaid** ` ```mermaid flowchart``` ` — renders on GitHub and most docs; best for larger branching graphs.
- **Mermaid `sequenceDiagram`** — when ordering and hand-offs between nodes/services matter more than the graph shape.
- **Swimlanes** (ASCII columns or Mermaid) — when responsibilities split across actors (e.g. workflow vs. GitHub vs. a human approver).

Choose whatever a human grasps fastest, and optimize the diagram for that human — this lives in a `※※` block, the human-facing half of the file. `※※` content is discarded by the parser, so any diagram costs nothing at runtime.

## Language

Write the workflow file entirely in **English** — `name`, every config key, all node ids, and every `∆` prompt body. A user's brief may arrive in any language; translate the intent, not the syntax. Only the `※※` comment blocks may be written in the user's spoken language.
