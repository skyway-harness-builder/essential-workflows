#!/bin/bash
set -euo pipefail
# The diagnose prompt receives this output; "@ " stops Claude Code reading @<path> as a file to attach.
exec > >(LC_ALL=C sed 's/@/@ /g') 2>&1
# Flat layout (<dir>/<name>.sky) or directory-unit layout (<dir>/<name>/workflow.sky, as installed by skyway library install).
SKY_FILE="${SKY_DIR:-}/${SKY_NAME:-}.sky"
if [ ! -f "$SKY_FILE" ]; then
  SKY_FILE="${SKY_DIR:-}/${SKY_NAME:-}/workflow.sky"
fi
if [ ! -f "$SKY_FILE" ]; then
  echo "NOT_FOUND: ${SKY_DIR:-}/${SKY_NAME:-}.sky and $SKY_FILE"
  exit 1
fi
if [ -z "${SKY_RUN:-}" ]; then
  echo "NO_RUN_ID"
  exit 1
fi
echo "=== run id ==="
echo "$SKY_RUN"
echo "=== run logs (best-effort) ==="
# A long run log would overflow the prompt: keep the start and the end.
LOG=$(mktemp)
trap 'rm -f "$LOG"' EXIT
skyway logs "$SKY_RUN" >"$LOG" 2>&1 || echo "LOGS_UNAVAILABLE: $SKY_RUN" >>"$LOG"
SIZE=$(($(wc -c <"$LOG")))
if [ "$SIZE" -gt 80000 ]; then
  head -c 20000 "$LOG"
  printf '\n[... log cut: %s of %s bytes left out; full log: skyway logs %s ...]\n' "$((SIZE - 80000))" "$SIZE" "$SKY_RUN"
  tail -c 60000 "$LOG"
else
  cat "$LOG"
fi
echo "=== workflow source: $SKY_FILE ==="
cat "$SKY_FILE"
