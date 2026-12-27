#!/bin/bash
set -euo pipefail
DIR="$SKY_DIR"
SKY_BIN="${SKY_CLI:-skyway}"
# `run` takes a workflow name and resolves it below <repo>/.sky/workflows, never a path.
DIR=$(CDPATH='' cd -- "$DIR" && pwd)
case "$DIR" in
  */.sky/workflows) ROOT=${DIR%/.sky/workflows} ;;
  *)
    ROOT=$(mktemp -d)
    trap 'rm -f "$ROOT/.sky/workflows"; rmdir "$ROOT/.sky" "$ROOT" || true' EXIT
    mkdir "$ROOT/.sky"
    ln -s "$DIR" "$ROOT/.sky/workflows"
    ;;
esac
printf '%s\n' "$SKY_OUTPUT_DISCOVER" | while IFS='	' read -r name _; do
  [ -n "$name" ] || continue
  case "$name" in discovered\ *) continue ;; esac
  out="$("$SKY_BIN" run "$name" --repo "$ROOT" --dry-run 2>&1)" && code=0 || code=$?
  # The loader warns about every unparseable sibling; keep only the warning for this file.
  # The path is quoted in the warning when it holds a space.
  out="$(printf '%s\n' "$out" | awk -v f="/$name.sky" '!/WARN loadFromDir/ || index($0, f " ") || index($0, f "\" ")')"
  # A file that does not load, or declares another name, can resolve to a same-named workflow elsewhere.
  # A here-string, so a large output cannot SIGPIPE a producer and turn a match into a miss.
  if grep -q 'WARN loadFromDir' <<<"$out"; then code=1; fi
  # Only the meta block declares the name. Compared as a string: a name may hold regex characters.
  declared="$(sed -n '/^⊕meta⊕/,/^⊕⊕/s/^[[:space:]]*name[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$DIR/$name.sky")"
  if [ "$declared" != "$name" ]; then
    code=1; out="error: $name.sky does not declare name = \"$name\""
  fi
  firsterr="$(printf '%s\n' "$out" | grep -iE 'error|fail|missing|required|undefined|unresolved|not found' | head -n 1 || true)"
  warn="$(printf '%s\n' "$out" | grep 'WARN loadFromDir' | head -n 1 || true)"
  [ -z "$warn" ] || firsterr="$warn"
  [ -n "$firsterr" ] || firsterr="$(printf '%s\n' "$out" | head -n 1 || true)"
  if [ "$code" -eq 0 ]; then
    status='PASS'
  elif [ -z "$warn" ] && grep -qiE 'required var|missing var|--vars|undefined var|unresolved var|template var' <<<"$out"; then
    status='SKIP'
  else
    status='FAIL'
  fi
  printf '%s\t%s\t%s\n' "$status" "$name" "$firsterr"
done
