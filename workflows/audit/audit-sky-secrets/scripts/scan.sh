#!/bin/bash
set -euo pipefail
export LC_ALL=C
DIR="${SKY_DIR:-}"
if [ ! -d "$DIR" ]; then echo "[secrets] no such dir: $DIR"; exit 1; fi
# Workflow keys whose value can read the environment, also indented or dotted.
KEYS='^[[:space:]]*(bash|http|loop|mcp_servers)([.][A-Za-z0-9_.-]+)?[[:space:]]*='
# The engine takes a bash_file path with or without quotes, with a comment behind it.
BASH_FILE='^[[:space:]]*bash_file[[:space:]]*=[[:space:]]*("([^"]+)"|([^[:space:]#"]+))[[:space:]]*(#.*)?$'
WORDS='token|secret|password|passwd|apikey|api_key|credential'
rc=0
total=0
scripts=0
script_nodes=0
outside=0
unparsed=0
other=0
assumed_any=0

# Names read in the text on stdin: $NAME, ${NAME}, ${#NAME}, ${!NAME} and ${env:NAME}.
reads() { grep -oE '[$]([{][#!]?)?(env:)?[A-Za-z_][A-Za-z0-9_]*' | sed -E 's/^[$]([{][#!]?)?(env:)?//' | sort -u; }

# A script's own variable: the first thing the script does with the name is to assign it.
# An assignment that reads the same name, as in X="${X:-}", is a read. declare, readonly and
# export without a value assign nothing.
own() { # <name>, script without comment lines on stdin
  awk -v n="$1" '
    BEGIN {
      cmd = "(^[[:space:]]*|([;({]|&&|[|][|])[[:space:]]*|(then|do|else|while|until|if) +)"
      rd = "[$]([{][#!]?)?" n "([^A-Za-z0-9_]|$)"
      set = "(" cmd "|(local|export|declare|readonly|typeset)( +-[A-Za-z]+)* +)" n "([[][^]]*[]])?[+]?="
      decl = cmd "(IFS=[^ ]* +)?(for|local|read)( +[-A-Za-z0-9_]+)* +" n "([ ;]|$)"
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

# The meta block itself. An example of one inside a comment or a prompt is not a declaration;
# each block ends only at its own closing line, so a comment mark inside a prompt stays text.
meta() { # <file>
  awk '{ t = $0; gsub(/^[ \t\r]+|[ \t\r]+$/, "", t) }
    end != "" { if (t == end) { end = ""; inmeta = 0 } else if (inmeta) print; next }
    t ~ /^※.*※$/ { end = "※※"; next }
    t == "⊕meta⊕" { end = "⊕⊕"; inmeta = 1; next }
    t ~ /^§.+§$/ { end = "§§"; next }
    t ~ /^∆.+∆$/ { end = "∆∆"; next }' "$1"
}

# Print the secret-shaped names on stdin that the declared list does not hold.
undeclared() { # <declared names, one per line>
  local u
  while IFS= read -r u; do
    case "$u" in '' | SKY_* | BASH_*) continue ;; esac
    printf '%s' "$u" | grep -qE '_' || printf '%s' "$u" | grep -qiE "$WORDS" || continue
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
  declared=$(meta "$f" | grep -oE '^[[:space:]]*secrets[[:space:]]*=[[:space:]]*\[[^]]*\]' | grep -oE '"[A-Za-z_][A-Za-z0-9_]*"' | tr -d '"' || true)
  used=$(grep -E "$KEYS" "$f" | reads || true)
  flag "$rel" "$(printf '%s\n' "$used" | undeclared "$declared")"
  script_nodes=$((script_nodes + $(grep -cE '^[[:space:]]*script([.]runtime)?[[:space:]]*=' "$f" || true)))
  # A bash_file line that BASH_FILE cannot read is counted, never dropped.
  lines=$(grep -cE '^[[:space:]]*bash_file[[:space:]]*=' "$f" || true)
  unparsed=$((unparsed + lines - $(grep -cE "$BASH_FILE" "$f" || true)))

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
    mine=""
    for u in $(printf '%s\n' "$code" | reads || true); do
      if printf '%s\n' "$code" | own "$u"; then mine="$mine$u"$'\n'; else used="$used$u"$'\n'; fi
    done
    flag "$rel -> $ref" "$(printf '%s' "$used" | undeclared "$declared")"
    # The rule above is a guess, so say which credential-looking names it let through.
    assumed=$(printf '%s' "$mine" | grep -iE "$WORDS" | undeclared "$declared" || true)
    if [ -n "$assumed" ]; then echo "[secrets] assumed to be the script's own, check: $rel -> $ref:$assumed"; assumed_any=1; fi
  done <<<"$(sed -nE "s/$BASH_FILE/\2\3/p" "$f")"
done

# Count the .sky files the two patterns above do not reach, and fail on a folder that cannot be read.
unlisted() { # <find output>
  echo "FAIL  could not list all of $DIR:"
  printf '%s\n' "$1" | grep -v '^\./' | sed 's/^/    /' || true
  rc=1
}
if ! listing=$(cd "$DIR" && find . -name '*.sky' ! -type d 2>&1); then unlisted "$listing"; fi
# find does not enter a symlinked folder, so list those one by one.
while IFS= read -r link; do
  [ -n "$link" ] && [ -d "$DIR/$link" ] || continue
  if ! more=$(cd "$DIR" && find -L "$link" -name '*.sky' ! -type d 2>&1); then unlisted "$more"; fi
  listing="$listing"$'\n'"$more"
done <<<"$(cd "$DIR" && find . -type l 2>/dev/null || true)"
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
if [ "$unparsed" -gt 0 ]; then left="$left, $unparsed bash_file line(s) that could not be read"; fi
if [ "$script_nodes" -gt 0 ]; then left="$left, $script_nodes script node(s)"; fi
if [ "$other" -gt 0 ]; then left="$left, $other other .sky file(s) below $DIR"; fi
if [ -n "$left" ]; then echo "[secrets] NOT checked: ${left#, }"; fi
if [ "$rc" -ne 0 ]; then echo "[secrets] see the FAIL lines; declare real env refs in secrets = [...]"
elif [ "$assumed_any" -eq 1 ]; then echo "[secrets] nothing flagged, but check the assumed names above before you trust it"
else echo "[secrets] no undeclared secret-shaped env reads found in what was checked"; fi
exit "$rc"
