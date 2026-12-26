#!/bin/bash
set -euo pipefail
# The explain prompt receives this output; "@ " stops Claude Code reading @<path> as a file to attach.
exec > >(LC_ALL=C sed 's/@/@ /g') 2>&1
F="$SKY_DIR/$SKY_NAME.sky"
if [ ! -f "$F" ]; then
  echo "ERROR: no such .sky file: $F" >&2
  exit 1
fi
echo "resolved: $F"
