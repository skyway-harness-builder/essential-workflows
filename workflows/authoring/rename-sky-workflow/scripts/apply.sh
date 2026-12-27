#!/bin/bash
set -euo pipefail
export LC_ALL=C
# Checked again here: the gate can stay open for an hour after find ran.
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
if [ ! -f "$OLD" ]; then echo "[rename] no workflow at $OLD"; exit 1; fi
if [ -e "$NEW" ] || [ -L "$NEW" ]; then echo "[rename] target already exists: $NEW"; exit 1; fi

# Refuse before the first write whatever would stop the rewrite half way.
refuse() { echo "[rename] $1, nothing changed"; exit 1; }
# The name must end there, so a longer name that starts with it is left alone.
ref="skyway run $SKY_NAME(\$|[^A-Za-z0-9_-])"
[ -w "$SKY_DIR" ] || refuse "$SKY_DIR is not writable"
for f in "$SKY_DIR"/*.sky; do
  [ -e "$f" ] || continue
  [ -r "$f" ] || refuse "$f is not readable"
  [ "$f" = "$OLD" ] || grep -qE "$ref" "$f" || continue
  if [ -L "$f" ] || [ ! -w "$f" ]; then refuse "$f is a symlink or read-only"; fi
done
sed -n '/^⊕meta⊕/,/^⊕⊕/p' "$OLD" | grep "^name = \"$SKY_NAME\"" >/dev/null || refuse "no line name = \"$SKY_NAME\" in the meta block of $OLD"

tmp=""
trap 'rm -f "$tmp"' EXIT
rewrite() { # <sed -E expression> <file>, keeping the file mode
  tmp=$(mktemp "$SKY_DIR/.rename.XXXXXX")
  cp -p "$2" "$tmp"
  sed -E "$1" "$2" > "$tmp"
  mv "$tmp" "$2"
}

git mv "$OLD" "$NEW" 2>/dev/null || mv "$OLD" "$NEW"
rewrite "/^⊕meta⊕/,/^⊕⊕/s/^name = \"$SKY_NAME\"/name = \"$SKY_NEW_NAME\"/" "$NEW"
for f in "$SKY_DIR"/*.sky; do
  [ -e "$f" ] || continue
  grep -qE "$ref" "$f" || continue
  rewrite "s/$ref/skyway run $SKY_NEW_NAME\\1/g" "$f"
done
echo "[rename] applied $SKY_NAME -> $SKY_NEW_NAME"
