---
short_description: Draft grouped release notes the moment a GitHub release is published — propose-only, you apply it.
long_description: Publishing a release with an empty or auto-generated body wastes the one moment users actually read your changelog. This workflow fires on release.published, walks the commits since the previous published tag, and drafts grouped notes (Features / Fixes / Other) that preserve anything hand-written in the release body. Nothing is written back; the draft ends with how to apply it after review, a `gh release edit` command, or a note to paste it in by hand when the current body was too long to read in full.
changelog:
  - version: "1.0.0"
    date: "2026-07-04"
    note: "Initial release."
---

Two nodes: **collect** (bash, `gh api` — repo, tag, previous tag, current body, commit list) then **draft** (sonnet: grouped notes + how to apply them).

- Trigger: `release.published` webhook; also runs manually via `skyway run draft-release-notes` (optional `--var tag=v1.2.3`).
- First release (no previous tag) falls back to the last 50 commits at the tag.
- Requires an authenticated `gh` CLI on the daemon host.
- If **collect** fails (no repo or no published release), the run stops there and no model is called.
