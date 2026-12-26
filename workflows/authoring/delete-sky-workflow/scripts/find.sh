#!/bin/bash
set -euo pipefail
case "$SKY_NAME" in
  '' | */*) echo "[delete] invalid name '$SKY_NAME': give a file name inside $SKY_DIR, without /"; exit 1 ;;
esac
F="$SKY_DIR/$SKY_NAME.sky"
if [ ! -f "$F" ]; then
  echo "[delete] no workflow at $F"
  echo "[delete] available in $SKY_DIR:"
  ls "$SKY_DIR" 2>/dev/null || true
  exit 1
fi
echo "[delete] found $F"
