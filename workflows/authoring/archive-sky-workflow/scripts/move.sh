#!/bin/bash
set -euo pipefail
DIR="$SKY_DIR"
NAME="$SKY_NAME"
case "$NAME" in
  '' | .. | */*) echo "ERROR: invalid name '$NAME': give a file name inside $DIR, without / and not '..'" >&2; exit 1 ;;
esac
MODE="${SKY_MODE:-archive}"
if [ "$MODE" = "restore" ]; then
  SOURCE="$DIR/_archive/$NAME.sky"
  DEST="$DIR/$NAME.sky"
else
  SOURCE="$DIR/$NAME.sky"
  DEST="$DIR/_archive/$NAME.sky"
fi
# Checked again here, before the first write: a file can appear while the gate is open.
if [ -e "$DEST" ] || [ -L "$DEST" ]; then echo "ERROR: destination already exists: $DEST" >&2; exit 1; fi
if [ "$MODE" = "archive" ]; then
  mkdir -p "$DIR/_archive"
  grep -v '^trigger\.' "$SOURCE" > "$SOURCE.tmp"
  mv "$SOURCE.tmp" "$SOURCE"
fi
if command -v git >/dev/null 2>&1 && git -C "$DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  # git -C resolves paths from DIR, so give it paths below DIR.
  git -C "$DIR" mv -- "${SOURCE#"$DIR"/}" "${DEST#"$DIR"/}" || mv "$SOURCE" "$DEST"
else
  mv "$SOURCE" "$DEST"
fi
echo "moved $SOURCE -> $DEST"
