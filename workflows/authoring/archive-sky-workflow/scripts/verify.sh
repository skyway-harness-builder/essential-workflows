#!/bin/bash
set -euo pipefail
DIR="$SKY_DIR"
NAME="$SKY_NAME"
MODE="${SKY_MODE:-archive}"
if [ "$MODE" = "restore" ]; then
  DEST="$DIR/$NAME.sky"
else
  DEST="$DIR/_archive/$NAME.sky"
fi
if [ ! -f "$DEST" ]; then
  echo "ERROR: moved file not found at $DEST" >&2
  exit 1
fi
skyway lint "$DEST"
