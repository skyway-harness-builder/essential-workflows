#!/bin/bash
set -euo pipefail
# Checked again here: the gate can stay open for an hour after find ran.
for n in "$SKY_NAME" "$SKY_NEW_NAME"; do
  case "$n" in
    '' | -* | *[!A-Za-z0-9_-]*) echo "[rename] invalid name '$n': use letters, digits, - and _ (no leading -)"; exit 1 ;;
  esac
done
OLD="$SKY_DIR/$SKY_NAME.sky"
NEW="$SKY_DIR/$SKY_NEW_NAME.sky"
if [ ! -f "$OLD" ]; then echo "[rename] no workflow at $OLD"; exit 1; fi
if [ -e "$NEW" ]; then echo "[rename] target already exists: $NEW"; exit 1; fi

tmp=""
trap 'rm -f "$tmp"' EXIT
rewrite() { # <sed -E expression> <file>, keeping the file mode
  tmp=$(mktemp "$SKY_DIR/.rename.XXXXXX")
  cp -p "$2" "$tmp"
  sed -E "$1" "$2" > "$tmp"
  mv "$tmp" "$2"
}

git mv "$OLD" "$NEW" 2>/dev/null || mv "$OLD" "$NEW"
rewrite "s/^name = \"$SKY_NAME\"/name = \"$SKY_NEW_NAME\"/" "$NEW"
# The name must end there, so a longer name that starts with it is left alone.
ref="skyway run $SKY_NAME(\$|[^A-Za-z0-9_-])"
for f in "$SKY_DIR"/*.sky; do
  [ -e "$f" ] || continue
  grep -qE "$ref" "$f" || continue
  rewrite "s/$ref/skyway run $SKY_NEW_NAME\\1/g" "$f"
done
echo "[rename] applied $SKY_NAME -> $SKY_NEW_NAME"
