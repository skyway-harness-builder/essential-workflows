#!/bin/bash
set -euo pipefail
SRC="$SKY_SOURCE"
DST="$SKY_DIR"
digest() { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi | cut -d' ' -f1; }
# The PASS list belongs to this run only: NUL-ended "<sha256> <F|L> <name>" records
# (F: file, L: symlink). The first output line hands its path and checksum on.
LIST="$(mktemp "${TMPDIR:-/tmp}/sky-import-stage.XXXXXX")"
STAGED=0
trap 'if [ "$STAGED" -eq 0 ]; then rm "$LIST"; fi' EXIT
REPORT=""
say() { REPORT="$REPORT$1"$'\n'; }
PASS=0
FAIL=0
SKIP=0
for f in "$SRC"/*.sky; do
  [ -e "$f" ] || continue
  NAME="${f##*/}"
  # A newline in a file name must not add lines to what the approver reads.
  SHOWN="${NAME//[[:cntrl:]]/?}"
  if [ -e "$DST/$NAME" ] || [ -L "$DST/$NAME" ]; then
    say "SKIP  $SHOWN (already exists in target)"
    SKIP=$((SKIP+1))
    continue
  fi
  # A FIFO or a device would never end.
  if [ ! -f "$f" ]; then
    say "FAIL  $SHOWN (not a regular file)"
    FAIL=$((FAIL+1))
    continue
  fi
  KIND=F
  if [ -L "$f" ]; then KIND=L; fi
  # Hashed before lint: a later edit no longer matches, so finalize leaves the file out.
  # Silenced: bash would print the raw file name in its "cannot open" error.
  SUM="$({ digest < "$f"; } 2>/dev/null)" || SUM=""
  if CODES="$(skyway lint "$f" 2>&1)"; then
    say "PASS  $SHOWN"
    printf '%s %s %s\0' "$SUM" "$KIND" "$NAME" >> "$LIST"
    PASS=$((PASS+1))
  else
    SUMMARY="$(printf '%s' "$CODES" | grep -Eo 'SKY-[A-Z]+-[0-9]+' | sort -u | tr '\n' ',' | sed 's/,$//' || true)"
    [ -n "$SUMMARY" ] || SUMMARY="lint-failed"
    say "FAIL  $SHOWN ($SUMMARY)"
    FAIL=$((FAIL+1))
  fi
done
# Silenced too: the staged line below has to be the first line of the output.
LIST_SUM="$({ digest < "$LIST"; } 2>/dev/null)"
STAGED=1
printf 'staged: %s %s\n' "$LIST_SUM" "$LIST"
printf '%s' "$REPORT"
echo "---"
echo "validate summary: pass=$PASS fail=$FAIL skip=$SKIP"
