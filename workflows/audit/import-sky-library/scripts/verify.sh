#!/bin/bash
set -euo pipefail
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
FAILED=0
CHECKED=0
while IFS= read -r -d '' REC; do
  NAME="${REC#* }"
  NAME="${NAME#* }"
  SHOWN="${NAME//[[:cntrl:]]/?}"
  TARGET="$DST/$NAME"
  [ -e "$TARGET" ] || continue
  CHECKED=$((CHECKED+1))
  if skyway lint "$TARGET" >/dev/null 2>&1; then
    echo "OK    $SHOWN"
  else
    echo "BROKEN $SHOWN (lint failed after import)"
    FAILED=$((FAILED+1))
  fi
done < "$LIST"
rm "$LIST"
echo "---"
echo "verify: checked=$CHECKED broken=$FAILED"
if [ "$FAILED" -ne 0 ]; then echo "ERROR: $FAILED imported file(s) fail lint" >&2; exit 1; fi
echo "import complete: all imported files lint clean"
