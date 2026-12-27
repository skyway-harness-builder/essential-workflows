#!/bin/bash
set -euo pipefail
DIR="$SKY_DIR"
SKY_BIN="${SKY_CLI:-skyway}"
# `run` takes a workflow name and resolves it below <repo>/.sky/workflows, never a path.
DIR=$(cd "$DIR" && pwd)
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
  out="$(printf '%s\n' "$out" | awk -v f="/$name.sky " '!/WARN loadFromDir/ || index($0, f)')"
  firsterr="$(printf '%s\n' "$out" | grep -iE 'error|fail|missing|required|undefined|unresolved' | head -n 1 || true)"
  [ -n "$firsterr" ] || firsterr="$(printf '%s\n' "$out" | head -n 1 || true)"
  if [ "$code" -eq 0 ]; then
    status='PASS'
  elif printf '%s\n' "$out" | grep -qiE 'required var|missing var|--vars|undefined var|unresolved var|template var'; then
    status='SKIP'
  else
    status='FAIL'
  fi
  printf '%s\t%s\t%s\n' "$status" "$name" "$firsterr"
done
