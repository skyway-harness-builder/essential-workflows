#!/bin/bash
set -euo pipefail
LISTENS="$(cat /tmp/sky-orphan-listens.path)"
EMITS="$(cat /tmp/sky-orphan-emits.path)"
DEAD_LISTENERS="$(mktemp /tmp/sky-orphan-dead-listeners.XXXXXX)"
DEAD_SIGNALS="$(mktemp /tmp/sky-orphan-dead-signals.XXXXXX)"
printf '%s\n' "$DEAD_LISTENERS" > /tmp/sky-orphan-dead-listeners.path
printf '%s\n' "$DEAD_SIGNALS" > /tmp/sky-orphan-dead-signals.path
TAB="$(printf '\t')"
# Lines of the second file whose event (the whole first field) is not in the first file.
unpaired() { awk -F'\t' 'FILENAME == ARGV[1] { other[$1] = 1; next } !($1 in other)' "$1" "$2" | sort -s -t "$TAB" -k1,1; }
unpaired "$EMITS" "$LISTENS" > "$DEAD_LISTENERS"
unpaired "$LISTENS" "$EMITS" > "$DEAD_SIGNALS"
printf 'matched: %s dead listener(s), %s dead signal(s)\n' "$(wc -l < "$DEAD_LISTENERS" | tr -d ' ')" "$(wc -l < "$DEAD_SIGNALS" | tr -d ' ')"
