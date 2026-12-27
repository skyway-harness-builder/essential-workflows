---
name: sky-workflow-authoring
description: Complete reference for authoring a valid Skylence .sky workflow — four-delimiter format, every meta and node option, all trigger types, the variable/template grammar, MUST/MUST NOT rules, and the full SKY-WF-* lint-code table. Use when writing or fixing a .sky file.
category: skylence
tags: [skylence, sky, workflow, authoring, lint, dag, reference]
---

# Authoring a .sky Workflow

A `.sky` file defines a DAG of execution nodes plus trigger metadata. The parser uses four Unicode delimiter blocks; every opener and closer must be alone on its line. This skill is self-contained — no marketplace plugin is required to author or lint a workflow. It mirrors the machine-readable language surface emitted by `skyway describe --format json`.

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

## Minimal Example

```
⊕meta⊕
name = "smoke-test"
description = "Manual smoke test"
output_style = "terse"
⊕⊕

§work§
bash = "echo 'hello'"
§§
```

## `⊕meta⊕` — Workflow Options

| Key | Type | Notes |
|-----|------|-------|
| `name` | string | **Required.** kebab-case; must match the filename. |
| `description` | string | **Required.** |
| `output_style` | string | `"terse"` appends a response-compression directive to every Claude prompt. Invalid value → SKY-WF-033. |
| `max_budget_usd` | number | Aggregate USD cap across all nodes in one run. |
| `claude.isolation` | string | `"strict"` or `"loose"`; unset, the runtime default applies (strict in the daemon, loose under `skyway run`). `strict` runs `--bare` (suppresses hooks); `loose` loads project settings and is required by `permissions = "interactive"`. Invalid → SKY-WF-051. |
| `secrets` | []string | Env-var names reachable via `${env:NAME}` in `mcp_servers` and `http` nodes. |
| `mcp_servers` | object | Per-workflow MCP servers, merged with the managed mcp.json per run. Invalid shape → SKY-WF-049; name collision → SKY-WF-050. |
| `hooks.pre_tool_use` | object | `{"inject":"Run the tests before committing.","deny":["WebFetch"]}`: workflow-level tool gating. Either key may be omitted; `"*"` in `deny` blocks every tool. `inject` needs `claude.isolation = "loose"` (SKY-WF-117). |
| `learnings` | object | `{"exclude":["patterns"],"max_bytes":16384}`: compound-knowledge injection (floor; overridable per node). Categories: `execution-rules`, `patterns`, `anti-patterns`, `project-notes`. `only` replaces `exclude`; setting both is invalid. Invalid → SKY-WF-062. |
| `run_doc` | bool | Generate a shared scratchpad skeleton at run start (used by spawn/council). |
| `ui` | string | Path to a dashboard UI card file describing the **whole workflow** for the outer workflow card. Same resolution rules as the node-level `ui` key: `"ui/workflow"` (extensionless) → locale set: `ui/workflow.<lang>.md` (e.g. `ui/workflow.en.md`, `ui/workflow.nl.md`); `"ui/overview.md"` → single file (locale "default"). The markdown file may have YAML frontmatter with `short_description` (one-line), `long_description` (problem + backstory), and a `changelog` list (`version`, `date` (optional), `note`); the body is freeform markdown rendered into the workflow card. Pure UI — ignored by the DAG engine. An extensionless path with no matching file → SKY-WF-103 (warning); lint does not check that a `.md` path exists. |
| `params.<name>.*` | object | Declared run inputs. See Params below. |
| `trigger.*` | — | Exactly one trigger. See below. |

## Params

Declare run inputs in `⊕meta⊕` as dotted keys, one field per line:

```
params.service.type = "string"
params.service.required = true
params.service.description = "Service to deploy."
params.replicas.type = "number"
params.replicas.default = 2
params.skip-tests.type = "boolean"
params.skip-tests.default = false
params.env.type = "enum"
params.env.enum = ["staging","prod"]
params.env.default = "staging"
```

| Field | Notes |
|-------|-------|
| `type` | **Required.** `"string"`, `"number"`, `"boolean"` or `"enum"`. |
| `required` | `true` or `false` (default). |
| `default` | Must match `type`; for `enum`, one of the listed values. |
| `description` | string |
| `enum` | Non-empty list of non-empty strings. Required for `type = "enum"`, invalid otherwise. |

A name starts with a letter or `_` and continues with letters, digits, `_` or `-`; a dot would split the key. A bad declaration → SKY-WF-116.

Pass values with `skyway run <name> --var service=api --var replicas=3`; an `invoke` node passes them in `vars`, as strings. Once a workflow declares `params`, a run enforces them: a `required` param with no default must be passed (SKY-RUN-054). A value of the wrong type or outside `enum` is rejected, and so is a `--var` that no param declares (SKY-RUN-055). An empty value (`--var env=`) counts as not passed: the default applies, and a `required` param without one fails. A param with no default stays literal `{{name}}` in the prompt when not passed, and renders empty when passed empty. Values reach prompts as `{{service}}` and bash as `$SKY_SERVICE` (uppercased, `-` → `_`: `skip-tests` → `$SKY_SKIP_TESTS`).

`--issue` and `--pr` set the vars `issue.number` and `pr.number`, so a workflow with `params` rejects them unless it declares those names. A dotted key can't (the dot splits it); use the JSON form, on a line above any `params.<name>.*` lines: `params = {"issue.number":{"type":"number"},"pr.number":{"type":"number"}}`.

## MCP Servers & Transports

`mcp_servers` is a JSON object; each entry picks a transport via `type`: `stdio` (subprocess), `http` (streamable HTTP, the modern remote transport), or `sse` (deprecated, do not use).

```
mcp_servers = {"remote": {"type": "http", "url": "http://localhost:9000/mcp"}, "local": {"type": "stdio", "command": "npx", "args": ["-y", "pkg", "mcp"]}}
```

Each node is a fresh Claude session, so transport choice is mostly about **startup cost, not per-message latency**:

| Want | Use | Why |
|------|-----|-----|
| A tool sky already ships (file read/edit, grep) | nothing: use the built-in `skylence_*` tools | served in-process over HTTP, zero spawn, no config |
| An external server hit by several or parallel nodes | a shared `http` daemon (`type:"http"`, `url`) | one running server, every node connects instantly, no contention |
| A one-off in a single node | `stdio` | fine, but each node spawns its own subprocess |

`http` and in-process servers pay no per-session startup. `stdio` spawns a fresh subprocess on **every node** (cold-start cost), and parallel nodes spawning the same stdio server contend. Never use `sse`.

> **stdio + `allowed_tools` waits before the first turn.** When a node both restricts tools (`allowed_tools`) and uses a `stdio` server, the runner holds the first prompt ~10s (`SKY_MCP_READY_DELAY_MS`) so the server finishes connecting first; otherwise the still-connecting tool is filtered from the model's view and reported "not available." `http` and in-process servers have no such wait. One more reason to prefer a shared `http` daemon for any server hit by multiple nodes.

## Outbound transport (email, Slack, webhooks)

When a workflow must send email, post to Slack, or call a webhook sink, do not hand-write curl in orchestration nodes. Use this order of preference:

1. **Invoke a library micro-workflow** — `invoke = {"target":"send-email","vars":{"to":"ops@example.com","subject":"Deploy finished","content":"All checks passed."}}` or `invoke = {"target":"post-slack","vars":{"webhook_env_name":"SLACK_WEBHOOK_URL","text":"Deploy finished"}}`. Deterministic, versioned, lint-checked. No `retry` on sinks.
2. **HTTP node** — when the sink has a stable URL and auth fits the secrets allowlist: `http = {"url":"https://api.example.com/notify","method":"POST","headers":{"Authorization":"Bearer ${env:TOKEN}"},"body":"{\"text\":\"Deploy finished\"}","timeout_s":30}`. Declare every `${env:NAME}` in `secrets`, here `secrets = ["TOKEN"]`. No `retry` on sinks.
3. **Bash + curl** — bespoke sinks only. Build JSON with `jq -n` (never inline quoting). Always `curl --fail --max-time 30`. Read bearer tokens from the shell env (`"$SKY_MAIL_TOKEN"`, `"$EMAIL_API_TOKEN"`). No `retry` on sinks.

The `send-email` micro-workflow POSTs to `http://127.0.0.1:3090/api/mail/send` with `Authorization: Bearer "${EMAIL_API_TOKEN:-$SKY_MAIL_TOKEN}"`. The daemon injects `SKY_MAIL_TOKEN` into every run subprocess.

## Triggers

Set **exactly one**. With no trigger block, the workflow is **manual** — run via `skyway run <name>` (pass inputs with `--var key=value`). `trigger.manual = true` is tolerated and means the same thing.

| Trigger | Keys |
|---------|------|
| Manual | (no trigger block) — `skyway run <name> --var k=v` |
| GitHub | `trigger.github.events = ["issues.opened","pull_request.opened","issue_comment.created","check_run.completed"]` (names are `<event>.<action>`, matched exactly; an event without an action, such as `push`, uses the bare name); `trigger.github.label = "..."`; `trigger.github.fork_policy = "trusted-only"` (default `"deny"`; also `"allow"`); `trigger.github.trusted_authors = ["octocat"]` (used with `"trusted-only"`); `trigger.github.check_run = {"conclusion":"failure","name":"CI"}` (requires `check_run.completed` in events — SKY-WF-094; bad conclusion → SKY-WF-093) |
| Sky event | `trigger.sky_event.event = "deploy.completed"` — exact name emitted by another workflow's `emit` |
| Schedule | `trigger.schedule.cron = "0 3 * * *"` (required, standard 5-field `min hour dom mon dow`); `trigger.schedule.timezone = "Europe/Brussels"` (optional IANA name, defaults UTC). Missing cron → SKY-WF-096; bad expr → SKY-WF-097; bad timezone → SKY-WF-098. The daemon must be running for schedules to fire. |
| Sentry / Linear / Jira | `trigger.sentry.events = ["issue.created"]`, `trigger.linear.events = ["Issue.create"]`, `trigger.jira.events = ["jira:issue_created"]`: generic event-list triggers, names matched exactly (empty list → SKY-WF-095) |

**Schedule timezone & DST.** Schedule times resolve against an explicit IANA timezone — never the host's OS-local zone. Resolution order: `trigger.schedule.timezone` → the daemon's `SKY_SCHEDULE_TIMEZONE` config default → `UTC`. Because resolution uses IANA names, DST is handled by wall-clock: `0 3 * * *` fires at **03:00 local in both winter and summer** (the UTC offset shifts, the hour does not). At a spring-forward gap the run advances to the next valid time; at a fall-back overlap it fires once. Use a region name like `Europe/Brussels`, not a fixed offset or `Local` (rejected by SKY-WF-098). Note: `trigger.cron` (top-level) is **not** a trigger — the key is `trigger.schedule.cron`.

## Node Common Keys (any node kind)

| Key | Type | Notes |
|-----|------|-------|
| `depends_on` | []string | Node IDs this node waits for. Their output is `$<id>.output` in prompt/http/eval, `invoke.vars` values and `spawn` worker prompts, and `$SKY_OUTPUT_<ID>` in bash/script. Unknown ref → SKY-WF-021. |
| `when` | string | Condition; node skipped if false. See grammar below. |
| `model` | string | Alias `sonnet` (default if omitted), `opus`, `haiku` or `fable`, which Claude Code resolves to the newest model in that family, or a full ID such as `claude-sonnet-5-5` to pin one (`fable` and full IDs need a skyway built with workflow-lint v1.9.0+). Not required — runtime defaults to sonnet. |
| `effort` | string | Claude effort level, e.g. `"max"` (extended thinking). |
| `isolation` | string | `worktree` or `worktree-run` — run in a dedicated git worktree (per-node; torn down after the node). |
| `keep_branch` | bool | Retain the worktree branch after cleanup. |
| `max_budget_usd` | number | Per-node USD spend cap. |
| `max_turns` | integer | Max Claude reasoning turns (≥ 1). |
| `trigger_rule` | string | `all_done` (default: runs after a failed dependency too), `all_success`, `one_success`, `one_failure`. Set it on every node with `depends_on` (`one_success` for the join of exclusive `when` branches). Invalid → SKY-WF-032. |
| `chain_from` | string | Node ID whose Claude session to resume. Must be in `depends_on` (SKY-WF-042); target must be a prompt/command node (SKY-WF-043); only valid on prompt/command nodes (SKY-WF-041). |
| `context` | string | `fresh` (reset inherited session) or `shared` (adopt first dep's session). |
| `skills` | []string | Skill names; each `.claude/skills/<name>/SKILL.md` is injected via `--append-system-prompt`. |
| `system_prompt` | string | Per-node system-prompt override. |
| `fallback_model` | string | Model used when the primary is overloaded. |
| `mcp_config` | string | Path to a per-node mcp.json override. |
| `allowed_tools` / `denied_tools` | []string | Tool allowlist / blocklist. |
| `permissions` | string | `interactive` enables `--permission-prompt-tool` (requires `claude.isolation = "loose"` — SKY-WF-059). |
| `thinking` | object | JSON, e.g. `{"mode": "adaptive"}`. Parsed but not forwarded to the CLI yet. `"enabled"` (with `budget_tokens`) returns HTTP 400 on Fable 5.x, Opus 5.5/5/4.8/4.7, Sonnet 5.5/5 and Haiku 5.5; `"disabled"` returns 400 on Fable 5.x, Opus 5.5 and Sonnet 5.5, and on Haiku 5.5 / Opus 5 above effort `high`. Use `"adaptive"` and set depth with `effort`. |
| `sandbox` | object | JSON, e.g. `{"filesystem": {"allow": ["rel/path"]}}` → `--add-dir`. Absolute/escaping path → SKY-WF-054. |
| `links` | []string | Codebase names whose paths are injected via `--add-dir`. Empty/with separator → SKY-WF-092. |
| `learnings` | object | Per-node override of the workflow learnings config. |
| `hooks` | object | Per-node hooks, event name → list of rules: `{"PreToolUse":[{"matcher":"Bash","response":"deny"}]}`. `matcher` is a regex on the tool name (empty matches all); `response` is `"allow"`, `"deny"` or text to inject; `timeout` (seconds) is parsed, not enforced yet. Needs `claude.isolation = "loose"` in `⊕meta⊕`; strict's `--bare` skips them (SKY-WF-117). |
| `retry` | object | `{"max_attempts":3,"delay_ms":2000,"on_error":"transient"}`. `max_attempts` 1–5; `delay_ms` 1000–60000, defaults to 2000; `on_error` is `"transient"` (default) or `"all"`. |
| `output_format` | object | JSON Schema for structured output → `--json-schema`, e.g. `{"type":"object","required":["x"],"properties":{"x":{"type":"string"}}}`. Invalid schema → SKY-WF-060. |
| `emit` | object\|string | Sky event emitted on success: `"evt.name"` or `{"name":"evt","payload":{"k":"v"}}`. |
| `safety` | string | `requires_permission` suppresses SKY-WF-063 on a destructive bash node. |
| `ui` | string | Path to a dashboard UI card file (relative to the `.sky` file). Two forms: `"ui/<step>"` (extensionless) → locale set: resolves `ui/<step>.<lang>.md` (e.g. `ui/review.en.md`, `ui/review.nl.md`); `"ui/<step>.md"` → single file (locale "default"). Each file may have YAML frontmatter (`short_description`, `long_description`); markdown body is rendered to HTML in the node card. Pure UI — ignored by the DAG engine. An extensionless path with no matching file → SKY-WF-103 (warning); lint does not check that a `.md` path exists. The same frontmatter keys (`short_description`, `long_description`) are shared with the workflow-level `ui` key in `⊕meta⊕` (which additionally supports a `changelog` list). |

## Node Kinds

Exactly one execution kind per node (more than one → SKY-WF-024; none → SKY-WF-022). `loop` and `foreach` are modifiers that wrap the body kind.

| Kind | Keys |
|------|------|
| prompt | a `∆<id>∆` block (the prompt text). `model` selects the Claude model. |
| command | `command = ".sky/commands/<name>.md"`; optional `∆` block appended. Missing file → SKY-WF-010. |
| bash | `bash = "single-line shell command"`. No `∆` block. For multi-line scripts use `bash_file = "./scripts/<name>.sh"` (place the file in a `scripts/` subdirectory alongside the `.sky` file). Triple-quoted strings (`bash = """..."""`) are not supported and cause SKY-WF-001. |
| script | `script = {"runtime":"bun","timeout":30000,"deps":["zod"]}`; body from the `∆` block. `runtime` is `"bun"` or `"uv"`; `timeout` is in ms (default 30000). Bad runtime/templated deps → SKY-WF-052; binary missing → SKY-WF-053. |
| http | `http = {"url":"https://api.example.com/items","method":"GET","headers":{"Accept":"application/json"},"expect_status":200,"timeout_s":30}`. Only `url` is required (SKY-WF-034). `method` defaults to GET; `body` is a string; `expect_status` 0 (default) accepts any 2xx; `timeout_s` defaults to 30. |
| eval | `eval = {"source":"$build.output","contains":"OK"}`: exactly one of `contains`, `matches` (regex) or `equals` (SKY-WF-035/036). |
| loop | `loop = {"until":{"bash":"make test"},"max":10}`. Body can't be http/eval/wait (SKY-WF-037); `until` takes exactly one of `bash` or `eval`, the latter shaped like the eval node's object (SKY-WF-038); `max` defaults to 10, cap 100 (SKY-WF-046); `idle_timeout_ms`, beside `max`, is bash-only (SKY-WF-058). |
| foreach | `foreach = {"items":["a","b"],"max_concurrency":3}`. `items` may instead be a string holding a `$node.output` or `{{var}}` reference. Body must be exactly one of prompt/command/bash/bash_file/script (SKY-WF-105); `items` invalid/empty → SKY-WF-104; `max_concurrency` out of 0–32 → SKY-WF-106; `chain_from` into/out of the node → SKY-WF-107. Runs the body once per resolved item (default sequential; up to `max_concurrency` in parallel); child steps named `<node-id>.<index>`; aggregate output is a JSON array of per-item outputs in order. |
| wait | `wait = {"prompt":"Deploy to production?","channel":"manual","timeout":"24h","approvers":["alice"]}`. `channel` is `"manual"` (default) or `"webhook"`. Bad channel → SKY-WF-039; bad timeout → SKY-WF-040. |
| approval | structured gate extending wait: `approval = {"prompt":"Ship the release?","channel":"manual","timeout":"24h","approvers":["alice"],"capture_response":true,"on_reject":{"prompt":"Release rejected.","max_attempts":2}}`. `on_reject.max_attempts` is 0–10; `on_reject.prompt_node` names a direct `depends_on` prompt or command node to re-run. |
| cancel | `cancel = {"reason":"tests failed"}`: aborts the run; pair with `when`. |
| invoke | `invoke = {"target":"other-workflow","vars":{"k":"v"}}`: synchronous child run; `vars` values are strings. Literal target only (SKY-WF-064); no self-invoke (066); not inside a loop (065); must exist (067). |
| acquire_lock / release_lock | `acquire_lock = {"key":"deploy-prod","ttl":"10m"}`, then `release_lock = {"key":"deploy-prod"}` (ttl default 10m, max 1h, ignored on release). Missing key → SKY-WF-068; bad ttl → SKY-WF-069. |
| spawn | `spawn = {"workers":[{"id":"api","prompt":"Audit the API handlers.","model":"haiku"},{"id":"db","prompt":"Audit the queries."}],"max_wait":"25m","on_idle":"all","continue_prompt":"Finish and report.","boundary":{"own":["docs/*"],"must_not_edit":["go.mod"]}}`. `on_idle` is `"any"` or `"all"`; `boundary` takes either `read_only` (bool) or the `own` / `must_not_edit` path lists. Empty workers → 078; empty id/prompt → 079/080; bad max_wait → 081; bad on_idle → 082; contradictory boundary → 083; `**` glob → 084. |
| council | `council = {"members":[{"id":"security","prompt":"Review for security."},{"id":"performance","prompt":"Review for performance."}],"synthesis":"Merge into one recommendation.","max_wait":"25m","max_budget_usd":2}`: read-only advisors + synthesis. Empty members → 085; empty member → 086; empty synthesis → 087; bad max_wait → 088; negative budget → 089. |
| review | `review = {"base":"main","target":"feature/login","paths":["src/*.go"]}`: built-in read-only code review. `base` defaults to main; `target` is a branch or another git ref that exists in the repo, not a bare PR number; without it, HEAD is compared with `base` (uncommitted changes are not included). `paths` are globs in which `*` matches one path segment; if nothing matches, the diff is not filtered. Empty path entry → SKY-WF-091. |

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

## Templates & Variables

`{{var}}` expansion runs in **prompts, http `url`/`body`, eval `source`, `invoke.vars` values and `spawn` worker prompts** — **not** in `bash`, `script`, or `loop.until.bash` (use `$SKY_*` env vars there). A `foreach` node's body follows the same rule: `{{item}}`/`{{item_index}}`/`{{item_total}}` reach only the prompt/template channel; a bash/script body must read `$SKY_ITEM`/`$SKY_ITEM_INDEX`/`$SKY_ITEM_TOTAL` instead.

| Surface | Reference |
|---------|-----------|
| `∆` prompt, http `url`·`body`, eval `source`, `invoke.vars` values, `spawn` worker prompts | `{{issue.title}}`, `{{repo.full_name}}`, `{{name}}` and other `--var` keys; `$<id>.output`, `$<id>.output.field` |
| `bash` / `loop.until.bash` / `script` | `"$SKY_ISSUE_NUMBER"`, `"$SKY_OUTPUT_<ID>"`, `"$SKY_<UPPER_KEY>"`; in script: `process.env.SKY_OUTPUT_<ID>` |
| `foreach` prompt/command body | `{{item}}`, `{{item_index}}` (0-based), `{{item_total}}` |
| `foreach` bash/script body | `"$SKY_ITEM"`, `"$SKY_ITEM_INDEX"`, `"$SKY_ITEM_TOTAL"` |
| `mcp_servers` / `http` url·body·headers | `${env:NAME}` (must be in `secrets`) |
| `when` | `$node.output.field OP 'literal'` |

- `$SKY_OUTPUT_<ID>` uppercases the node id and replaces `-` with `_` (node `code-review` → `$SKY_OUTPUT_CODE_REVIEW`).
- Webhook payload keys flatten: `issue.number` → `$SKY_ISSUE_NUMBER`.
- `--var foo=bar` → `{{foo}}` in prompts, `$SKY_FOO` in bash.
- Filters (prompt/http/eval): `{{var|json}}` (quoted JSON value — required inside http.body JSON strings, else SKY-WF-047), `{{var|urlencode}}`.

## `when` Grammar

- `lhs == 'literal'` / `lhs != 'literal'` — RHS **must be single-quoted**; a bareword fails lint (SKY-WF-031), and skyway fails the node at run time with `malformed when-condition`.
- Boolean literal: `true` | `false` | `1` | `0` (empty string = false).
- Source: `workflow.EvaluateCondition` (workflow-lint), which skyway's runner also calls. Parse failure → SKY-WF-031; `$node.output` ref to an unknown node → SKY-WF-030. A ref to a node with no result yet (not in `depends_on`) fails the node at run time.

## Language

Write the workflow file entirely in **English** — `name`, every config key, all node ids, and every `∆` prompt body. A user's brief may arrive in any language; translate the intent, not the syntax. Only the `※※` comment blocks may be written in the user's spoken language.

## MUST

- **Lint before done:** `skyway lint <dir>/<file>.sky` must pass. Errors are blocking.
- **`name` matches the filename** (kebab-case).
- **Exactly one trigger** (or none = manual).
- **Set `trigger_rule` on every node with `depends_on`.** `all_success` on a gate, on every node below a gate and on every node with an outside or destructive effect (a repair step meant to run after a failure uses `one_failure`; the join of exclusive `when` branches uses `one_success`, which is only right when the branches exclude each other).
- **Quote the RHS of every `when`:** `when = "$x.output == 'value'"`.
- **`chain_from` must appear in `depends_on`** (SKY-WF-042) and target a prompt/command node (SKY-WF-043).
- **Shell-quote every `$SKY_*` in bash:** `"$SKY_ISSUE_NUMBER"`, never bare.
- **Declare every `${env:NAME}`** (used in `mcp_servers`/`http`) in `secrets` (SKY-WF-055).

## MUST NOT

- Use `{{var}}` in `bash`, `script`, or `loop.until.bash` — use `$SKY_*` env vars.
- Use `{{item}}`/`{{item_index}}`/`{{item_total}}` in a `foreach` node's bash/script body — use `$SKY_ITEM`/`$SKY_ITEM_INDEX`/`$SKY_ITEM_TOTAL` instead; the two channels never cross.
- Put a non-scalar (object/array) entry in a `foreach.items` literal array — only string entries are supported; a resolved item is always a scalar (numbers/bools arrive as their JSON text).
- Use `${env:NAME}` in `prompt`/`bash`/`eval`/`script` — it resolves only for `mcp_servers`/`http` (SKY-WF-057). In bash, read `"$GITHUB_TOKEN"` directly.
- Put a schedule under `trigger.cron` — the key is `trigger.schedule.cron`; a bare `trigger.cron` is not a recognized trigger.
- Use `trigger.github_status`: that key does not exist. For CI check-run failures use `trigger.github.events = ["check_run.completed"]` paired with `trigger.github.check_run = {"conclusion":"failure","name":"CI Name"}`.
- Write an object value as a TOML inline table (`=` inside the braces): use JSON (SKY-WF-001).
- Write multi-line bash inline: use `bash_file = "./scripts/<name>.sh"` instead; triple-quoted strings cause a parse error.
- Commit secrets/tokens/`.env`.
- Change an `output_format` schema without updating the `∆` prompt that produces it.
- Run a destructive bash command without `safety = "requires_permission"` (SKY-WF-063).
- Add an `emit` that re-triggers a workflow already in the ancestor chain — the chain depth cap is **5** and over-cap dispatch is silently suppressed.
- Put Claude Code magic keywords — `ultrathink`, `ultraplan`, `ultrareview`, `ultracode` — in a `∆` prompt body. They are meant for interactive Claude Code, not workflow authoring. `ultrathink`, `ultraplan` and `ultrareview` are flagged by SKY-WF-061: they still fire under `skyway run` (sky drives Claude via `--input-format stream-json`, not `-p`), and `ultrathink` injects a "reason thoroughly" nudge you did not intend and cannot control per-node. Express intent explicitly instead: write what you want the node to do, and set reasoning via `effort = "..."` or `thinking = {"mode":"adaptive"}` on the node, never via a keyword in the prose.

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
