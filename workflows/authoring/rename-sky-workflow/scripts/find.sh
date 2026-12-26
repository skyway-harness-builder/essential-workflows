#!/bin/bash
set -euo pipefail
# Both names go into file paths and regexes, so only plain file-name characters pass.
for n in "$SKY_NAME" "$SKY_NEW_NAME"; do
  case "$n" in
    '' | -* | *[!A-Za-z0-9_-]*) echo "[rename] invalid name '$n': use letters, digits, - and _ (no leading -)"; exit 1 ;;
  esac
done
OLD="$SKY_DIR/$SKY_NAME.sky"
NEW="$SKY_DIR/$SKY_NEW_NAME.sky"
if [ ! -f "$OLD" ]; then echo "[rename] no workflow at $OLD"; echo "[rename] available in $SKY_DIR:"; ls "$SKY_DIR" 2>/dev/null || true; exit 1; fi
if [ -e "$NEW" ]; then echo "[rename] target already exists: $NEW"; exit 1; fi
echo "[rename] $SKY_NAME -> $SKY_NEW_NAME"
echo "[rename] 'skyway run $SKY_NAME' references in $SKY_DIR:"
grep -HnE "skyway run $SKY_NAME(\$|[^A-Za-z0-9_-])" "$SKY_DIR"/*.sky || echo "  (none)"
