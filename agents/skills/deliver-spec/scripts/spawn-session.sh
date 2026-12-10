#!/usr/bin/env bash
# Open a Claude session in a new Herdr tab of the current workspace, in auto
# mode, and send it its first prompt without waiting for the turn to finish.
# Usage: spawn-session.sh <agent-name> <tab-label> <cwd> <prompt>
# Prints the pane id hosting the new agent.
set -euo pipefail

name=$1 label=$2 cwd=$3 prompt=$4

if [ "${HERDR_ENV:-}" != 1 ]; then
  echo "not running inside a Herdr pane" >&2
  exit 2
fi

pane=$(herdr tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$cwd" \
  --label "$label" --no-focus | command jq -r '.result.root_pane.pane_id')

herdr agent start "$name" --kind claude --pane "$pane" --timeout 60000 \
  -- --permission-mode auto >/dev/null

herdr agent prompt "$name" "$prompt" >/dev/null
echo "$pane"
