#!/usr/bin/env bash
# gen-skills.sh: generate the focused skills from sky-workflow-authoring.
#
# sky-workflow-authoring/SKILL.md is the only hand-edited source. Each generated
# SKILL.md is a header plus whole "## " sections copied from it, so the focused
# skills cannot drift from the full one.
#
# Zero external dependencies (bash, awk, cmp, mktemp).
# Usage: gen-skills.sh [--check]
#   (no argument)  write the generated SKILL.md files
#   --check        write nothing in the tree; fail naming each stale file
# Exit 0 on success, 1 on a stale file or a bad source, 2 on a bad argument.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_REL=".claude/skills/sky-workflow-authoring/SKILL.md"
SOURCE="$REPO_ROOT/$SOURCE_REL"
GENERATED="sky-workflow-lint sky-diagramming"

case "$#:${1:-}" in
  0:) check=0 ;;
  1:--check) check=1 ;;
  *)
    echo "usage: gen-skills.sh [--check]" >&2
    exit 2
    ;;
esac

# Print the source section under the exact heading "## $1", up to the next
# heading of level 1 or 2. A heading inside a code fence is ordinary text.
# Fails on a missing, duplicated or empty section and on an unclosed fence.
section() {
  awk -v want="## $1" '
    match($0, /^ ? ? ?(```+|~~~+)/) {
      mark = substr($0, RSTART, RLENGTH)
      sub(/^ +/, "", mark)
      rest = substr($0, RSTART + RLENGTH)
      if (fence == "") {
        # An inline span such as ```x``` at line start opens nothing.
        if (mark !~ /^`/ || index(rest, "`") == 0) fence = mark
      } else if (substr(mark, 1, 1) == substr(fence, 1, 1) &&
                 length(mark) >= length(fence) && rest ~ /^[ \t]*$/) {
        fence = ""
      }
    }
    fence == "" && /^##? / {
      inside = ($0 == want)
      if (inside) found++
    }
    inside {
      line[++n] = $0
      if (n > 1 && $0 !~ /^[ \t]*$/) body = 1
    }
    END {
      if (found != 1 || !body || fence != "") exit 1
      while (n > 0 && line[n] ~ /^[ \t]*$/) n--
      for (i = 1; i <= n; i++) print line[i]
    }
  ' "$SOURCE" || {
    echo "  ERROR $SOURCE_REL: section '## $1' is missing, duplicated, empty or inside an unclosed fence" >&2
    return 1
  }
}

# render <name> <title> <tags> <description> <heading>...
render() {
  local name="$1" title="$2" tags="$3" description="$4" heading
  shift 4
  printf -- '---\nname: %s\ndescription: %s\ncategory: skylence\ntags: [%s]\n---\n\n' \
    "$name" "$description" "$tags"
  printf '<!-- Generated from %s. Do not edit; run: bash scripts/gen-skills.sh -->\n\n' "$SOURCE_REL"
  printf '# %s\n' "$title"
  for heading in "$@"; do
    echo
    section "$heading" || return 1
  done
}

if [ ! -f "$SOURCE" ]; then
  echo "  ERROR source not found: $SOURCE_REL" >&2
  exit 1
fi

# Render everything before touching the tree: a bad source changes nothing.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

render sky-workflow-lint "SKY-WF-* Lint Codes" \
  "skylence, sky, workflow, lint, errors" \
  "Lint code table and self-check for fixing SKY-WF-* errors in .sky workflows. Use when reading skyway lint output and applying fixes." \
  "Lint Codes (SKY-WF-*)" \
  "Common Fixes" \
  "Self-Check Before Finishing" \
  >"$tmp/sky-workflow-lint"

render sky-diagramming "Diagramming a .sky Workflow" \
  "skylence, sky, workflow, diagram, docs" \
  "Document a .sky workflow for human readers, covering the delimiter blocks, comment and annotation rules, DAG shape and diagram choice. Use when drawing or updating a workflow diagram or its ※※ comments." \
  "Two Audiences (read this first)" \
  "Delimiter Blocks" \
  "DAG Shape & Data Flow" \
  "Language" \
  >"$tmp/sky-diagramming"

stale=0
for name in $GENERATED; do
  rel=".claude/skills/$name/SKILL.md"
  if [ "$check" -eq 1 ]; then
    if ! cmp -s "$tmp/$name" "$REPO_ROOT/$rel"; then
      echo "  STALE $rel" >&2
      stale=1
    fi
  else
    mkdir -p "$REPO_ROOT/.claude/skills/$name"
    mv "$tmp/$name" "$REPO_ROOT/$rel"
    echo "wrote $rel"
  fi
done

if [ "$stale" -ne 0 ]; then
  echo "generated skills are stale; run: bash scripts/gen-skills.sh" >&2
  exit 1
fi
if [ "$check" -eq 1 ]; then
  echo "  OK  generated skills are current"
fi
