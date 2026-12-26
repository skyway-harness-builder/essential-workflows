#!/bin/bash
set -euo pipefail
export LC_ALL=C
OLD="$SKY_DIR/$SKY_NAME.sky"
NEW="$SKY_DIR/$SKY_NEW_NAME.sky"
if [ -e "$OLD" ] || [ -L "$OLD" ]; then echo "[rename] $OLD is still there, the rename did not happen"; exit 1; fi
skyway lint "$NEW"
# lint does not compare the meta name with the file name, so check that here.
if ! sed -n '/^⊕meta⊕/,/^⊕⊕/p' "$NEW" | grep "^name = \"$SKY_NEW_NAME\"" >/dev/null; then echo "[rename] meta name in $NEW is not $SKY_NEW_NAME, fix it by hand"; exit 1; fi
# apply rewrites only `skyway run <old>`. Warn about that form, and about the ones it leaves:
# options before the name, a quoted name, and invoke targets.
run="sky(way)? run[[:space:]]([^;&|]*[^A-Za-z0-9_-])?$SKY_NAME([^A-Za-z0-9_-]|\$)"
invoke="(invoke|target)[^;]*[\"']$SKY_NAME\\\\?[\"']"
left=$(grep -rlE -e "$run" -e "$invoke" "$SKY_DIR" 2>/dev/null || true)
if [ -n "$left" ]; then echo "[rename] WARNING '$SKY_NAME' may still be referenced, check by hand:"; printf '%s\n' "$left" | sed 's/^/    /'; fi
echo "[rename] done -> $NEW"
