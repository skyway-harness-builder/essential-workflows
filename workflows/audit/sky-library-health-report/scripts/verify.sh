#!/bin/bash
set -euo pipefail
DIR="$SKY_DIR"
OUT="$DIR/HEALTH.md"
if [ ! -f "$OUT" ] || [ ! -s "$OUT" ]; then echo "ERROR: render did not produce a non-empty file $OUT" >&2; exit 1; fi
echo "wrote $OUT ($(wc -l < "$OUT" | tr -d ' ') lines)"
