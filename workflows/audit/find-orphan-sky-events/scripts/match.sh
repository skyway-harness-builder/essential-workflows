#!/bin/bash
set -euo pipefail
# The folder named by collect, checked before anything in it is read or removed.
SCRATCH="$(printf '%s\n' "${SKY_OUTPUT_COLLECT:-}" | sed -n 's/^scratch: //p' | head -n 1)"
case "${SCRATCH##*/}" in sky-orphan.??????) ;; *) SCRATCH="" ;; esac
if [ -z "$SCRATCH" ] || [ ! -d "$SCRATCH" ] || [ -L "$SCRATCH" ] || [ ! -O "$SCRATCH" ]; then
  echo "error: no usable scratch folder in the collect output" >&2; exit 2
fi
printf 'scratch: %s\n' "$SCRATCH"
TAB="$(printf '\t')"
# Lines of the second file whose event (the whole first field) is not in the first file.
unpaired() { awk -F'\t' 'FILENAME == ARGV[1] { other[$1] = 1; next } !($1 in other)' "$1" "$2" | sort -s -t "$TAB" -k1,1; }
unpaired "$SCRATCH/emits" "$SCRATCH/listens" > "$SCRATCH/dead-listeners"
unpaired "$SCRATCH/listens" "$SCRATCH/emits" > "$SCRATCH/dead-signals"
printf 'matched: %s dead listener(s), %s dead signal(s)\n' "$(wc -l < "$SCRATCH/dead-listeners" | tr -d ' ')" "$(wc -l < "$SCRATCH/dead-signals" | tr -d ' ')"
