#!/bin/bash
set -euo pipefail
SRC="$SKY_SOURCE"
DST="$SKY_DIR"
digest() { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi | cut -d' ' -f1; }
# validate's FIRST output line names its list and the list's checksum. No later line
# counts, since file names follow it. Check both before use; the path must be absolute.
read -r TAG LIST_SUM LIST <<EOF
${SKY_OUTPUT_VALIDATE:-}
EOF
case "$LIST" in /*) ;; *) LIST="" ;; esac
case "${LIST##*/}" in sky-import-stage.??????) ;; *) LIST="" ;; esac
if [ "$TAG" != "staged:" ] || [ -z "$LIST" ] || [ ! -f "$LIST" ] || [ -L "$LIST" ] || [ ! -O "$LIST" ] || [ "$(digest < "$LIST")" != "$LIST_SUM" ]; then
  echo "ERROR: staging list missing, or not the one validate wrote" >&2; exit 1
fi
# Each source is copied first and the copy is checked, so the bytes that land are the approved ones.
COPIES="$(mktemp -d "${TMPDIR:-/tmp}/sky-import-copy.XXXXXX")"
trap 'if [ -e "$COPIES/file" ]; then rm "$COPIES/file"; fi; rmdir "$COPIES"' EXIT
KEPT=0
SKIPPED=0
skip() { echo "SKIPPED  $SHOWN ($1)"; SKIPPED=$((SKIPPED+1)); }
while IFS= read -r -d '' REC; do
  SUM="${REC%% *}"
  REC="${REC#* }"
  KIND="${REC%% *}"
  NAME="${REC#* }"
  SHOWN="${NAME//[[:cntrl:]]/?}"
  f="$SRC/$NAME"
  if [ -e "$DST/$NAME" ] || [ -L "$DST/$NAME" ]; then
    skip "appeared in target since validate"
  elif [ "$KIND" = F ] && [ -L "$f" ]; then
    skip "became a symlink since validate"
  elif [ ! -f "$f" ] || ! cp "$f" "$COPIES/file"; then
    skip "gone or unreadable since validate"
  elif [ "$(digest < "$COPIES/file")" != "$SUM" ]; then
    skip "changed since validate"
  elif ! (set -C; : > "$DST/$NAME") 2>/dev/null; then
    # noclobber creates the name atomically, so a file or symlink there now stays as it is.
    if [ ! -e "$DST/$NAME" ] && [ ! -L "$DST/$NAME" ]; then
      echo "ERROR: cannot write $SHOWN in the target" >&2; exit 1
    fi
    skip "appeared in target since validate"
  elif ! cat "$COPIES/file" > "$DST/$NAME"; then
    rm "$DST/$NAME"
    echo "ERROR: copy of $SHOWN failed, nothing of it left in the target" >&2; exit 1
  else
    echo "KEPT     $SHOWN"
    KEPT=$((KEPT+1))
  fi
  if [ -e "$COPIES/file" ]; then rm "$COPIES/file"; fi
done < "$LIST"
echo "---"
echo "manifest: kept=$KEPT skipped=$SKIPPED (rejected files were never staged)"
