#!/bin/bash
set -euo pipefail
SRC="$SKY_SOURCE"
DST="$SKY_DIR"
digest() { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi | cut -d' ' -f1; }
# validate's first line names its list and the list's checksum. Check both before use.
read -r _ LIST_SUM LIST <<EOF
$(printf '%s\n' "${SKY_OUTPUT_VALIDATE:-}" | grep -E '^staged: [0-9a-f]{64} ' || true)
EOF
case "${LIST##*/}" in sky-import-stage.??????) ;; *) LIST="" ;; esac
if [ -z "$LIST" ] || [ ! -f "$LIST" ] || [ -L "$LIST" ] || [ ! -O "$LIST" ] || [ "$(digest < "$LIST")" != "$LIST_SUM" ]; then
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
  else
    cp "$COPIES/file" "$DST/$NAME"
    echo "KEPT     $SHOWN"
    KEPT=$((KEPT+1))
  fi
  if [ -e "$COPIES/file" ]; then rm "$COPIES/file"; fi
done < "$LIST"
echo "---"
echo "manifest: kept=$KEPT skipped=$SKIPPED (rejected files were never staged)"
