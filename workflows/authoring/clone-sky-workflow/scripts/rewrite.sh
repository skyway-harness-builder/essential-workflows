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
DST="$SKY_DIR/$SKY_NEW_NAME.sky"
sed "s/^name = \"$SKY_NAME\"/name = \"$SKY_NEW_NAME\"/" "$DST" > "$DST.tmp" && mv "$DST.tmp" "$DST"
grep -v '^trigger\.' "$DST" > "$DST.tmp" && mv "$DST.tmp" "$DST"
stripped=$(grep -c '^trigger\.' "$DST" 2>/dev/null || echo 0)
echo "[clone] set name -> $SKY_NEW_NAME and neutralized trigger (remaining trigger lines: $stripped)"