#!/bin/bash
set -euo pipefail
DIR="$SKY_DIR"
if [ ! -d "$DIR" ]; then printf 'error: dir not found: %s\n' "$DIR" >&2; exit 2; fi
# Private to this run: match and report get the folder from this node's output.
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/sky-orphan.XXXXXX")"
LISTENS="$SCRATCH/listens"
EMITS="$SCRATCH/emits"
: > "$LISTENS"
: > "$EMITS"
COLLECTED=0
trap 'if [ "$COLLECTED" -eq 0 ]; then rm "$LISTENS" "$EMITS"; rmdir "$SCRATCH"; fi' EXIT
printf 'scratch: %s\n' "$SCRATCH"
found=0
for f in "$DIR"/*.sky; do
  [ -f "$f" ] || continue
  found=1
  # trigger.sky_event counts only in the meta block and emit only in a node block,
  # so comment blocks, prompt blocks and # lines never do.
  # LC_ALL=C reads bytes, so a stray non-UTF-8 byte cannot stop the step.
  BASE="${f##*/}" LISTENS="$LISTENS" EMITS="$EMITS" LC_ALL=C awk '
    # The string under a top-level key of a one-line JSON object.
    function member(s, key,    i, c, depth, str, last, want) {
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == "\"") {
          str = ""
          for (i++; i <= length(s) && (c = substr(s, i, 1)) != "\""; i++) {
            if (c == "\\") c = substr(s, ++i, 1)
            str = str c
          }
          if (want) return str
          last = str
        } else if (c == "{" || c == "[") { depth++; want = 0 }
        else if (c == "}" || c == "]") depth--
        else if (c == ":" && depth == 1 && tolower(last) == key) want = 1
        else if (c == ",") want = 0
      }
      return ""
    }
    # An event name written as "name", as name, or inside {...}.
    function event(v, key) {
      if (substr(v, 1, 1) == "{") return member(v, key)
      if (match(v, /^"[^"]*"/)) return substr(v, 2, RLENGTH - 2)
      return v
    }
    # Lines are trimmed first, as skyway does, so an indented delimiter counts too.
    { gsub(/^[ \t\r]+|[ \t\r]+$/, "") }
    skip != "" { if ($0 == skip) skip = ""; next }
    index($0, "※") == 1 { skip = "※※"; next }
    index($0, "∆") == 1 { skip = "∆∆"; next }
    index($0, "⊕⊕") == 1 || index($0, "§§") == 1 { block = ""; next }
    index($0, "⊕meta⊕") == 1 { block = "meta"; next }
    index($0, "§") == 1 { block = "node"; next }
    block == "meta" && match($0, /^trigger[ \t]*=[ \t]*\{.*"sky_event"[ \t]*:[ \t]*/) {
      ev = event(substr($0, RLENGTH + 1), "event")
      if (ev != "") print ev "\t" ENVIRON["BASE"] >> (ENVIRON["LISTENS"])
    }
    block == "meta" && match($0, /^[ \t]*trigger\.sky_event(\.event)?[ \t]*=[ \t]*/) {
      ev = event(substr($0, RLENGTH + 1), "event")
      if (ev != "") print ev "\t" ENVIRON["BASE"] >> (ENVIRON["LISTENS"])
    }
    block == "node" && match($0, /^[ \t]*emit(\.name)?[ \t]*=[ \t]*/) {
      ev = event(substr($0, RLENGTH + 1), "name")
      if (ev != "") print ev "\t" ENVIRON["BASE"] >> (ENVIRON["EMITS"])
    }
  ' < "$f"
done
if [ "$found" -eq 0 ]; then printf 'error: no .sky files in %s\n' "$DIR" >&2; exit 2; fi
COLLECTED=1
printf 'collected: %s listener edge(s), %s emit edge(s)\n' "$(wc -l < "$LISTENS" | tr -d ' ')" "$(wc -l < "$EMITS" | tr -d ' ')"
