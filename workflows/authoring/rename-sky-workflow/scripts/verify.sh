#!/bin/bash
set -euo pipefail
NEW="$SKY_DIR/$SKY_NEW_NAME.sky"
skyway lint "$NEW"
# lint does not compare the meta name with the file name, so check that here.
if ! grep -q "^name = \"$SKY_NEW_NAME\"" "$NEW"; then echo "[rename] meta name in $NEW is not $SKY_NEW_NAME, fix it by hand"; exit 1; fi
left=$(grep -rlE "skyway run $SKY_NAME(\$|[^A-Za-z0-9_-])" "$SKY_DIR" 2>/dev/null || true)
if [ -n "$left" ]; then echo "[rename] WARNING leftover 'skyway run $SKY_NAME' refs in:"; printf '%s\n' "$left" | sed 's/^/    /'; fi
echo "[rename] done -> $NEW"
