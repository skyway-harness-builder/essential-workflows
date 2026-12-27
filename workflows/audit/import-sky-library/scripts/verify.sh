#!/bin/bash
set -euo pipefail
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
