#!/bin/bash
set -euo pipefail
# The folder named by match, checked before anything in it is read or removed.
SCRATCH="$(printf '%s\n' "${SKY_OUTPUT_MATCH:-}" | sed -n 's/^scratch: //p' | head -n 1)"
case "${SCRATCH##*/}" in sky-orphan.??????) ;; *) SCRATCH="" ;; esac
if [ -z "$SCRATCH" ] || [ ! -d "$SCRATCH" ] || [ -L "$SCRATCH" ] || [ ! -O "$SCRATCH" ]; then
  echo "error: no usable scratch folder in the match output" >&2; exit 2
fi
DEAD_LISTENERS="$SCRATCH/dead-listeners"
DEAD_SIGNALS="$SCRATCH/dead-signals"
rc=0
printf '=== orphan sky_event report ===\n'
printf '\n-- DEAD LISTENERS (trigger.sky_event with no emitter) --\n'
if [ -s "$DEAD_LISTENERS" ]; then
  while IFS="$(printf '\t')" read -r ev file; do printf '  %s  <-  %s (listens, never emitted)\n' "$ev" "$file"; done < "$DEAD_LISTENERS"
  rc=1
else
  printf '  none\n'
fi
printf '\n-- DEAD SIGNALS (emit with no listener) --\n'
if [ -s "$DEAD_SIGNALS" ]; then
  while IFS="$(printf '\t')" read -r ev file; do printf '  %s  ->  %s (emitted, never listened)\n' "$ev" "$file"; done < "$DEAD_SIGNALS"
  rc=1
else
  printf '  none\n'
fi
rm "$DEAD_LISTENERS" "$DEAD_SIGNALS" "$SCRATCH/listens" "$SCRATCH/emits"
rmdir "$SCRATCH"
if [ "$rc" -ne 0 ]; then printf '\nFAIL: orphan event edges found.\n' >&2; else printf '\nOK: no orphan event edges.\n'; fi
exit "$rc"
