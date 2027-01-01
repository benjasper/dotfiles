#!/bin/bash
set -euo pipefail

TITLE=""
CONV_ID=""
WS=""

{
  IFS= read -r TITLE || true
  IFS= read -r CONV_ID || true
  IFS= read -r WS || true
} < <(
  jq -r '
    (.conversation_title // "" | gsub("[\r\n]+"; " ")),
    (.conversation_id // ""),
    ((.workspace.current_dir // .cwd // "") | sub("/+$"; "") | split("/") | last // "")
  ' 2>/dev/null || true
)

if [ -z "$TITLE" ] && [ -n "$CONV_ID" ]; then
  ANN_FILE="$HOME/.gemini/antigravity-cli/annotations/${CONV_ID}.pbtxt"
  if [ -r "$ANN_FILE" ]; then
    TITLE=$(sed -nE 's/^title:[[:space:]]*"(.*)"$/\1/p' "$ANN_FILE" | head -n 1 | sed 's/\\"/"/g; s/\\\\/\\/g')
  fi
fi

if [ -n "$TITLE" ]; then
  printf '%s\n' "$TITLE"
elif [ -n "$WS" ]; then
  printf '%s\n' "$WS"
else
  printf 'antigravity\n'
fi
