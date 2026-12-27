#!/bin/bash
set -euo pipefail
export LC_ALL=C
# Both names go into file paths and regexes, so only plain file-name characters pass.
for n in "$SKY_NAME" "$SKY_NEW_NAME"; do
  case "$n" in
    '' | -* | *[!A-Za-z0-9_-]*) echo "[rename] invalid name '$n': use letters, digits, - and _ (no leading -)"; exit 1 ;;
  esac
done
# skyway rejects a workflow name that does not start with a letter.
case "$SKY_NEW_NAME" in
  [A-Za-z]*) ;;
  *) echo "[rename] invalid new name '$SKY_NEW_NAME': it must start with a letter"; exit 1 ;;
esac
OLD="$SKY_DIR/$SKY_NAME.sky"
NEW="$SKY_DIR/$SKY_NEW_NAME.sky"
if [ ! -f "$OLD" ]; then echo "[rename] no workflow at $OLD"; echo "[rename] available in $SKY_DIR:"; ls "$SKY_DIR" 2>/dev/null || true; exit 1; fi
if [ -e "$NEW" ] || [ -L "$NEW" ]; then echo "[rename] target already exists: $NEW"; exit 1; fi

# Refuse before the gate whatever would stop the rewrite half way. apply.sh checks the same again.
refuse() { echo "[rename] $1, nothing changed"; exit 1; }
ref="skyway run $SKY_NAME(\$|[^A-Za-z0-9_-])"
[ -w "$SKY_DIR" ] || refuse "$SKY_DIR is not writable"
for f in "$SKY_DIR"/*.sky; do
  [ -e "$f" ] || continue
  [ -r "$f" ] || refuse "$f is not readable"
  [ "$f" = "$OLD" ] || grep -qE "$ref" "$f" || continue
  if [ -L "$f" ] || [ ! -w "$f" ]; then refuse "$f is a symlink or read-only"; fi
done
sed -n '/^⊕meta⊕/,/^⊕⊕/p' "$OLD" | grep "^name = \"$SKY_NAME\"" >/dev/null || refuse "no line name = \"$SKY_NAME\" in the meta block of $OLD"

echo "[rename] $SKY_NAME -> $SKY_NEW_NAME"
echo "[rename] 'skyway run $SKY_NAME' references in $SKY_DIR:"
# grep also exits non-zero for a dangling link or a folder named *.sky, so go by what it printed.
hits=$(grep -HnE "$ref" "$SKY_DIR"/*.sky 2>/dev/null || true)
if [ -n "$hits" ]; then printf '%s\n' "$hits"; else echo "  (none)"; fi
