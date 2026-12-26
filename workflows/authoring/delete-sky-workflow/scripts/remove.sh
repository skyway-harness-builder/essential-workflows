#!/bin/bash
set -euo pipefail
# Same rule as find.sh: the delete never depends on the gate alone.
case "$SKY_NAME" in
  '' | */*) echo "[delete] invalid name '$SKY_NAME': give a file name inside $SKY_DIR, without /"; exit 1 ;;
esac
F="$SKY_DIR/$SKY_NAME.sky"
rm "$F" && echo "[delete] removed $F"
