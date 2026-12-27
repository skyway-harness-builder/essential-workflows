#!/bin/bash
set -euo pipefail
export LC_ALL=C
# Both names go into file paths and a sed expression, so only plain file-name characters pass.
for n in "${SKY_NAME:-}" "${SKY_NEW_NAME:-}"; do
  case "$n" in
    '' | -* | *[!A-Za-z0-9_-]*) echo "[clone] invalid name '$n': use letters, digits, - and _ (no leading -)"; exit 1 ;;
  esac
done
# skyway rejects a workflow name that does not start with a letter.
case "${SKY_NEW_NAME:-}" in
  [A-Za-z]*) ;;
  *) echo "[clone] invalid new name '${SKY_NEW_NAME:-}': it must start with a letter"; exit 1 ;;
esac
SRC="${SKY_DIR:-}/${SKY_NAME:-}.sky"
DST="${SKY_DIR:-}/${SKY_NEW_NAME:-}.sky"
if [ ! -f "$SRC" ]; then echo "[clone] no source workflow at $SRC"; echo "[clone] available in ${SKY_DIR:-}:"; ls "${SKY_DIR:-}" 2>/dev/null || true; exit 1; fi
if [ -e "$DST" ]; then echo "[clone] destination already exists: $DST"; exit 1; fi
cp "$SRC" "$DST"
echo "[clone] copied $SKY_NAME -> $SKY_NEW_NAME"