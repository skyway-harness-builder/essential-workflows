#!/bin/bash
set -euo pipefail
# The report prompt receives this output; "@ " stops Claude Code reading @<path> as a file to attach.
exec > >(LC_ALL=C sed 's/@/@ /g') 2>&1
DIR="${SKY_DIR:-.sky/workflows}"
if [ ! -d "$DIR" ]; then echo "no such dir: $DIR" >&2; exit 1; fi
found=0
for f in "$DIR"/*.sky; do
  [ -e "$f" ] || continue
  found=$((found + 1))
  name=$(basename "$f" .sky)
  prompt_blocks=$(grep -cE '^[[:space:]]*∆[A-Za-z0-9_-]+∆[[:space:]]*$' "$f" || true)
  model_nodes=$(grep -cE '^[[:space:]]*model[[:space:]]*=' "$f" || true)
  claude_nodes=$prompt_blocks
  if [ "$model_nodes" -gt "$claude_nodes" ]; then claude_nodes=$model_nodes; fi
  if grep -qE '^[[:space:]]*max_budget_usd[[:space:]]*=' "$f"; then has_cap=yes; else has_cap=no; fi
  # Model families per node. A full ID counts as its family; a prompt node without `model` runs on sonnet.
  models=$(awk '
    { gsub(/^[[:space:]]+|[[:space:]]+$/, "") }  # the parser trims lines: CRLF and indented files are valid
    body != "" { if ($0 == body) body = ""; next }
    /^∆[A-Za-z0-9_-]+∆$/ { id = $0; gsub(/∆/, "", id); prompt[id] = 1; body = "∆∆"; next }
    /^※.*※$/ { body = "※※"; next }
    /^§§$/ { node = ""; next }
    /^§[A-Za-z0-9_-]+§$/ { node = $0; gsub(/§/, "", node); next }
    node != "" && /^script[[:space:]]*[.=]/ { other[node] = 1 }
    node != "" && /^model[[:space:]]*=/ {
      other[node] = 1
      if (match($0, /haiku|sonnet|opus|fable/)) print substr($0, RSTART, RLENGTH)
    }
    END { for (id in prompt) if (!(id in other)) print "sonnet" }
  ' "$f" | sort -u | paste -sd, -)
  [ -n "$models" ] || models=none
  printf '%s\t%s\t%s\t%s\n' "$name" "$claude_nodes" "$has_cap" "$models"
done
if [ "$found" -eq 0 ]; then echo "no .sky files in: $DIR" >&2; exit 1; fi
