#!/bin/bash
set -euo pipefail
export LC_ALL=C
DIR="${SKY_DIR:-}"
if [ ! -d "$DIR" ]; then echo "[secrets] no such dir: $DIR"; exit 1; fi
# Workflow keys whose value can read the environment, also indented or dotted.
KEYS='^[[:space:]]*(bash|http|loop|mcp_servers)([.][A-Za-z0-9_.-]+)?[[:space:]]*='
rc=0
total=0
scripts=0
script_nodes=0
outside=0
other=0

# Names read in the text on stdin: $NAME, ${NAME}, ${#NAME}, ${!NAME} and ${env:NAME}.
reads() { grep -oE '[$]([{][#!]?)?(env:)?[A-Za-z_][A-Za-z0-9_]*' | sed -E 's/^[$]([{][#!]?)?(env:)?//' | sort -u; }

# A script's own variable: the first thing the script does with the name is to assign it.
# An assignment that reads the same name, as in X="${X:-}", is a read.
own() { # <name>, script without comment lines on stdin
  awk -v n="$1" '
    BEGIN {
      cmd = "(^[[:space:]]*|([;({]|&&|[|][|])[[:space:]]*|(then|do|else|while|until|if) +)"
      rd = "[$]([{][#!]?)?" n "([^A-Za-z0-9_]|$)"
      set = "(" cmd "|(local|export|declare|readonly) +)" n "([[][^]]*[]])?[+]?="
      decl = cmd "(IFS=[^ ]* +)?(for|local|declare|readonly|read)( +[-A-Za-z0-9_]+)* +" n "([ ;]|$)"
      self = n "[+]?=[^;]*[$]([{][#!]?)?" n "([^A-Za-z0-9_]|$)"
    }
    {
      r = match($0, rd) ? RSTART : 0
      a = match($0, set) ? RSTART : 0
      if (match($0, decl) && (!a || RSTART < a)) a = RSTART
      if (!r && !a) next
      ours = (a && (!r || a <= r) && $0 !~ self)
      exit
    }
    END { exit !ours }'
}

# Print the secret-shaped names on stdin that the declared list does not hold.
undeclared() { # <declared names, one per line>
  local u
  while IFS= read -r u; do
    case "$u" in '' | SKY_* | BASH_*) continue ;; esac
    printf '%s' "$u" | grep -qE '_' || printf '%s' "$u" | grep -qiE 'token|secret|password|passwd|apikey|credential' || continue
    printf '%s\n' "$1" | grep -qx "$u" && continue
    printf ' %s' "$u"
  done
}

flag() { # <label> <names>
  if [ -n "$2" ]; then echo "FAIL  $1:$2"; rc=1; fi
}

for f in "$DIR"/*.sky "$DIR"/*/workflow.sky; do
  [ -e "$f" ] || [ -L "$f" ] || continue
  total=$((total + 1))
  rel=${f#"$DIR"/}
  if [ ! -f "$f" ] || [ ! -r "$f" ]; then echo "FAIL  $rel: not a readable file"; rc=1; continue; fi
  declared=$(sed -n '/^⊕meta⊕/,/^⊕⊕/p' "$f" | grep -oE '^[[:space:]]*secrets[[:space:]]*=[[:space:]]*\[[^]]*\]' | grep -oE '"[A-Za-z_][A-Za-z0-9_]*"' | tr -d '"' || true)
  used=$(grep -E "$KEYS" "$f" | reads || true)
  flag "$rel" "$(printf '%s\n' "$used" | undeclared "$declared")"
  script_nodes=$((script_nodes + $(grep -cE '^[[:space:]]*script([.]runtime)?[[:space:]]*=' "$f" || true)))

  base=$(dirname "$f")
  root=$(cd "$base" && pwd -P)
  while IFS= read -r ref; do
    [ -n "$ref" ] || continue
    case "$ref" in /*) path=$ref ;; *) path=$base/$ref ;; esac
    real=$(cd "$(dirname "$path")" 2>/dev/null && pwd -P) || real=""
    if [ ! -f "$path" ] || [ ! -r "$path" ] || [ -z "$real" ]; then echo "FAIL  $rel -> $ref: not a readable file"; rc=1; continue; fi
    case "$real/" in "$root"/*) ;; *) outside=$((outside + 1)); continue ;; esac
    if [ -L "$path" ]; then outside=$((outside + 1)); continue; fi
    scripts=$((scripts + 1))
    code=$(sed '/^[[:space:]]*#/d' "$path")
    used=""
    for u in $(printf '%s\n' "$code" | reads || true); do
      printf '%s\n' "$code" | own "$u" || used="$used$u"$'\n'
    done
    flag "$rel -> $ref" "$(printf '%s' "$used" | undeclared "$declared")"
  done < <(sed -nE 's/^[[:space:]]*bash_file[[:space:]]*=[[:space:]]*"(.*)"[[:space:]]*$/\1/p' "$f")
done

# Count the .sky files the two patterns above do not reach, and fail on a folder that cannot be read.
if ! listing=$(cd "$DIR" && find . -name '*.sky' ! -type d 2>&1); then
  echo "FAIL  could not list all of $DIR:"
  printf '%s\n' "$listing" | grep -v '^\./' | sed 's/^/    /' || true
  rc=1
fi
while IFS= read -r p; do
  case "$p" in ./*) p=${p#./} ;; *) continue ;; esac
  case "$p" in
    .* | */.* | */*/*) other=$((other + 1)) ;;
    */workflow.sky) ;;
    */*) other=$((other + 1)) ;;
  esac
done <<<"$listing"

if [ "$total" -eq 0 ]; then echo "[secrets] no .sky files in $DIR, nothing was scanned"; exit 1; fi
echo "[secrets] checked: $total .sky file(s), $scripts bash_file script(s)"
left=""
if [ "$outside" -gt 0 ]; then left="$left, $outside bash_file script(s) outside the workflow folder or symlinked"; fi
if [ "$script_nodes" -gt 0 ]; then left="$left, $script_nodes script node(s)"; fi
if [ "$other" -gt 0 ]; then left="$left, $other other .sky file(s) below $DIR"; fi
if [ -n "$left" ]; then echo "[secrets] NOT checked: ${left#, }"; fi
if [ "$rc" -eq 0 ]; then echo "[secrets] no undeclared secret-shaped env reads found in what was checked"; else echo "[secrets] see the FAIL lines; declare real env refs in secrets = [...]"; fi
exit "$rc"
