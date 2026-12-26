#!/bin/bash
set -euo pipefail
DIR="${SKY_DIR:-}"
if [ ! -d "$DIR" ]; then echo "[secrets] no such dir: $DIR"; exit 1; fi
rc=0
total=0
for f in "$DIR"/*.sky; do
  [ -e "$f" ] || continue
  total=$((total + 1))
  declared=$(grep -oE 'secrets[[:space:]]*=[[:space:]]*\[[^]]*\]' "$f" | grep -oE '"[A-Za-z_][A-Za-z0-9_]*"' | tr -d '"' | sort -u || true)
  used=$(grep -E '^(bash|http)' "$f" | grep -oE '[$][{]?[A-Za-z_][A-Za-z0-9_]*' | tr -d '{$' | sort -u | grep -vE '^SKY_' || true)
  flagged=""
  for u in $used; do
    printf '%s' "$u" | grep -qE '_' || printf '%s' "$u" | grep -qiE 'token|secret|password|passwd|apikey|credential' || continue
    printf '%s\n' "$declared" | grep -qx "$u" && continue
    flagged="$flagged $u"
  done
  if [ -n "$flagged" ]; then echo "FAIL  $(basename "$f"):$flagged"; rc=1; fi
done
if [ "$total" -eq 0 ]; then echo "[secrets] no .sky files in $DIR, nothing was scanned"; exit 1; fi
if [ "$rc" -eq 0 ]; then echo "[secrets] no undeclared secret-shaped env reads found"; else echo "[secrets] undeclared secret-shaped env refs; declare real ones in secrets = [...]"; fi
exit "$rc"
